import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

import '../data/audio_fetch.dart';
import '../data/source_failure.dart';
import '../db/database.dart';
import '../local/folder_failure.dart';
import '../local/local_library.dart';
import '../local/podcast_folders.dart';
import '../models/addresses.dart';
import '../models/byte_size.dart';
import '../models/paths.dart';
import '../models/podcast_episode.dart';
import 'download_keep_alive.dart';
import 'feed_files.dart';
import 'stored_feeds.dart';

/// Why an episode is not downloaded.
sealed class DownloadFailure implements Failure {
  const DownloadFailure();

  @override
  String toString() {
    return message;
  }
}

/// The audio is not whole in the cache of the app.
final class AudioNotFetched extends DownloadFailure {
  const AudioNotFetched(this.cause);

  final SourceFailure cause;

  @override
  String get message {
    return cause.message;
  }
}

/// The audio is not in the podcasts folder.
final class AudioNotSaved extends DownloadFailure {
  const AudioNotSaved(this.cause);

  final FolderFailure cause;

  @override
  String get message {
    return cause.message;
  }
}

/// State of one episode's download.
@immutable
class DownloadInfo {
  const DownloadInfo({
    required this.createdAt,
    required this.filePath,
    required this.item,
    required this.status,
    this.isProtected = false,
    this.receivedBytes = ByteSize.zero,
    this.totalBytes,
  });

  final DateTime createdAt;
  final FilePath filePath;

  /// A file that the app does not delete: it can be the user's own.
  final bool isProtected;

  final PodcastEpisode item;
  final ByteSize receivedBytes;
  final DownloadStatus status;
  final ByteSize? totalBytes;

  @override
  int get hashCode {
    return Object.hash(
      item,
      status,
      createdAt,
      filePath,
      isProtected,
      receivedBytes,
      totalBytes,
    );
  }

  bool get isDone {
    return status == DownloadStatus.done;
  }

  bool get isDownloading {
    return status == DownloadStatus.downloading;
  }

  /// Between 0 and 1, when the server sent the size.
  double? get progress {
    final total = totalBytes;
    if (total == null || total == ByteSize.zero) return null;
    return (receivedBytes.value / total.value).clamp(0.0, 1.0);
  }

  DownloadInfo copyWith({
    ByteSize? receivedBytes,
    DownloadStatus? status,
    ByteSize? totalBytes,
  }) {
    return DownloadInfo(
      createdAt: createdAt,
      filePath: filePath,
      isProtected: isProtected,
      item: item,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      status: status ?? this.status,
      totalBytes: totalBytes ?? this.totalBytes,
    );
  }

  /// A value: what the screens compare to know whether to rebuild.
  @override
  bool operator ==(Object other) {
    return other is DownloadInfo &&
        other.item == item &&
        other.status == status &&
        other.createdAt == createdAt &&
        other.filePath == filePath &&
        other.isProtected == isProtected &&
        other.receivedBytes == receivedBytes &&
        other.totalBytes == totalBytes;
  }
}

/// Downloads episodes through the cache into the podcasts folder, which has
/// the done files: design/podkast/feature/downloads-in-folder.md.
class DownloadManager extends ChangeNotifier {
  DownloadManager({
    required this._db,
    required this._folders,
    required this._library,
    required this._tempDirectory,
    DateTime Function()? clock,
    http.Client? httpClient,
    DownloadKeepAlive? keepAlive,
  }) : _clock = clock ?? DateTime.now,
       _http = httpClient ?? newHttpClient(),
       _keepAlive = keepAlive ?? const NoDownloadKeepAlive(),
       _feedFiles = FeedFiles(db: _db, library: _library),
       _stored = StoredFeeds(_db) {
    // A new file changes the badges and the lists.
    _library.addListener(notifyListeners);
  }

  /// Transfers at once; the other downloads wait their turn (shown as
  /// downloading, at 0 %).
  static const maxConcurrent = 3;

  /// Notifies listeners at most this often while bytes arrive.
  static const _progressInterval = Duration(milliseconds: 250);

  /// The running and the failed downloads.
  final Map<EpisodeKey, DownloadInfo> _byKey = {};

  /// The downloads that the end of the app cut: [resume] starts them again.
  final _interrupted = <EpisodeKey>[];

  /// The files out of the lists while the user can undo: see [setAside].
  final _aside = <FilePath, PodcastEpisode>{};

  /// The files out of the lists until the end of their [deleteAside].
  final _deleting = <FilePath>{};

  final Map<EpisodeKey, AudioFetch> _fetches = {};

  /// The count [_keepAlive] knows: the downloads running or waiting.
  int _heldFor = 0;

  int _running = 0;

  final _waiting = Queue<Completer<void>>();

  final DateTime Function() _clock;
  final AppDatabase _db;
  final FeedFiles _feedFiles;
  final PodcastFolders _folders;
  final http.Client _http;
  final DownloadKeepAlive _keepAlive;
  final LocalLibrary _library;

  /// The downloaded episodes and their podcasts: rows, kept while
  /// downloading.
  final StoredFeeds _stored;

  /// Where a download is fetched, before its copy into the folder.
  final Directory _tempDirectory;

  /// The running and failed downloads first, then every file that the app can
  /// delete; the newest first in each.
  List<DownloadInfo> get all {
    return [
      ..._byKey.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      ..._files.where((info) => !_isHidden(info.filePath)).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    ];
  }

  /// The files that wait for [deleteAside] or [putBack], of all the calls of
  /// [setAside].
  Set<FilePath> get aside {
    return {..._aside.keys};
  }

  /// The space that the files of [all] use.
  ByteSize get totalBytesOnDisk {
    return all
        .where((info) => info.isDone)
        .fold(
          ByteSize.zero,
          (sum, info) => sum + info.receivedBytes,
        );
  }

  /// The files of the folder that the app can delete.
  List<DownloadInfo> get _files {
    return [
      for (final PhoneFile(:item, :modified, :sizeInBytes) in _library.files)
        if (item.episode.audioUrl.file case final path? when _feedFiles.holds(path))
          DownloadInfo(
            createdAt: modified,
            filePath: path,
            item: item,
            receivedBytes: sizeInBytes,
            status: DownloadStatus.done,
            totalBytes: sizeInBytes,
          ),
    ];
  }

  /// Stops a download in progress, or forgets a failed one.
  Future<void> cancel(PodcastEpisode item) async {
    _fetches.remove(item.key)?.stop();
    _updateKeepAlive();
    await _forget(item.key);
  }

  /// Stops or forgets every download of one podcast. The files stay.
  Future<void> cancelAllFor(FeedUrl feedUrl) async {
    for (final info in _byKey.values.toList()) {
      if (info.item.podcast.feedUrl == feedUrl) await cancel(info.item);
    }
  }

  /// Stops or deletes the downloads of [items], but no file of the user.
  /// Returns how many files Android did not delete.
  Future<int> deleteAll(Iterable<PodcastEpisode> items) async {
    await _feedFiles.read();
    final paths = <FilePath>[];
    for (final item in items) {
      if (_byKey.containsKey(item.key)) await cancel(item);
      final audio = item.episode.audioUrl;
      final file = audio.isFile ? audio : localFileFor(item);
      final path = file?.file;
      if (path == null) continue;
      if (_feedFiles.holds(path)) {
        paths.add(path);
        continue;
      }
      debugPrint('Not deleted, no download of a feed: ${path.value}');
    }
    if (paths.isEmpty) return 0;
    if (await _library.deleteFiles(paths) case Err(:final failure)) {
      debugPrint('Not deleted: $failure');
    }
    // The scan after the delete tells what is still there.
    final there = {
      for (final file in _library.files) ?file.item.episode.audioUrl.file,
    };
    return paths.where(there.contains).length;
  }

  /// Deletes [files], but those that [putBack] put back. Returns how many
  /// files Android did not delete: they are in the lists again.
  Future<int> deleteAside(Set<FilePath> files) async {
    final items = {
      for (final path in files) path: ?_aside[path],
    };
    if (items.isEmpty) return 0;
    _aside.removeWhere((path, _) => items.containsKey(path));
    _deleting.addAll(items.keys);
    try {
      return await deleteAll(items.values);
    } finally {
      _deleting.removeAll(items.keys);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _library.removeListener(notifyListeners);
    unawaited(_feedFiles.dispose());
    for (final fetch in _fetches.values) {
      fetch.stop();
    }
    if (_heldFor > 0) unawaited(_keepAlive.release());
    _http.close();
    super.dispose();
  }

  /// Starts (or retries) downloading [item] into the folder. Completes when
  /// it ends.
  Future<void> download(PodcastEpisode item) async {
    final key = item.key;
    if (hasFile(item)) {
      // Asked again before the end of its delete.
      if (localFileFor(item)?.file case final path?) putBack({path});
      return;
    }
    if (_byKey[key]?.isDownloading ?? false) return;

    final fetch = AudioFetch(
      item,
      client: _http,
      directory: _tempDirectory,
    );
    final createdAt = _clock();
    _byKey[key] = DownloadInfo(
      createdAt: createdAt,
      filePath: FilePath(fetch.part.path),
      item: item,
      status: DownloadStatus.downloading,
    );
    // Before the first await: a cancel must find it.
    _fetches[key] = fetch;
    _updateKeepAlive();
    notifyListeners();
    try {
      await _runToEnd(fetch, createdAt);
    } finally {
      // After a cancel, a new download can have this key.
      if (identical(_fetches[key], fetch)) _fetches.remove(key);
      _updateKeepAlive();
      await fetch.part.deleteIfThere();
    }
  }

  /// The files of [feed] that the app can delete, also those set aside.
  List<PodcastEpisode> filesOf(FeedUrl feed) {
    return [
      for (final DownloadInfo(:item) in _files)
        if (item.podcast.feedUrl.folder case final folder? when _library.feedOf(folder) == feed) item,
    ];
  }

  /// Whether [item] has a file in the folder: a file of the folder itself,
  /// or the file of a feed episode in its linked folder.
  bool hasFile(PodcastEpisode item) {
    return item.episode.audioUrl.isFile || _library.fileOf(item) != null;
  }

  /// The download of [item]: running, failed, or done when it has a file.
  DownloadInfo? infoFor(PodcastEpisode item) {
    if (_byKey[item.key] case final info?) return info;
    final file = item.episode.audioUrl.isFile ? item.episode : _library.fileOf(item);
    final path = file?.audioUrl.file;
    if (file == null || path == null || _isHidden(path)) return null;
    final size = file.sizeInBytes ?? ByteSize.zero;
    return DownloadInfo(
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      filePath: path,
      isProtected: !_feedFiles.holds(path),
      item: item,
      receivedBytes: size,
      status: DownloadStatus.done,
      totalBytes: size,
    );
  }

  /// Loads the downloads. Those that the end of the app cut wait for
  /// [resume]; the rows of the old private downloads go.
  Future<void> load() async {
    // Nothing runs yet: a service that a destroyed engine held must stop.
    unawaited(_keepAlive.release());
    await _feedFiles.follow(notifyListeners);
    // And no part file is written: they are leftovers.
    await _deleteParts();
    final rows = await _db.select(_db.downloads).get();
    final items = await _stored.itemsOf([
      for (final row in rows) EpisodeKey.stored(row.episodeKey),
    ]);
    _byKey.clear();
    _interrupted.clear();
    for (final row in rows) {
      final key = EpisodeKey.stored(row.episodeKey);
      final item = items[key];
      final path = FilePath.tryParse(row.filePath);
      if (item == null || path == null || row.status == DownloadStatus.done) {
        await _deleteRow(key);
        continue;
      }
      if (row.status == DownloadStatus.downloading) _interrupted.add(key);
      _byKey[key] = DownloadInfo(
        createdAt: row.createdAt,
        filePath: path,
        item: item,
        receivedBytes: switch (ByteSize.tryParse(row.receivedBytes)) {
          final received? when row.status == DownloadStatus.failed => received,
          _ => ByteSize.zero,
        },
        status: row.status,
        totalBytes: ByteSize.tryParse(row.totalBytes),
      );
    }
    notifyListeners();
  }

  /// The file to play instead of streaming: the one of [item] in its linked
  /// folder.
  AudioUrl? localFileFor(PodcastEpisode item) {
    return switch (_library.fileOf(item)) {
      final file? => file.audioUrl,
      null => null,
    };
  }

  /// Shows [files] again, after [setAside].
  void putBack(Set<FilePath> files) {
    final before = _aside.length;
    _aside.removeWhere((path, _) => files.contains(path));
    if (_aside.length < before) notifyListeners();
  }

  /// Downloads again from zero what the end of the app cut, after the first
  /// scan: a file there wins. Completes when they end.
  Future<void> resume() async {
    final keys = [..._interrupted];
    _interrupted.clear();
    final restarted = <Future<void>>[];
    for (final key in keys) {
      final info = _byKey[key];
      if (info == null || !info.isDownloading) continue;
      _byKey.remove(key);
      if (hasFile(info.item)) {
        await _deleteRow(key);
        notifyListeners();
        continue;
      }
      restarted.add(download(info.item));
    }
    await Future.wait(restarted);
  }

  /// [resume], after the first [scan]. A scan that fails starts them too: if
  /// not, they stay cut until the next start.
  Future<void> resumeAfter(Future<void> scan) async {
    try {
      await scan;
    } finally {
      await resume();
    }
  }

  /// Takes the files of [items] out of the lists, before [deleteAside] or
  /// [putBack]. Returns the items with no file to delete.
  List<PodcastEpisode> setAside(Iterable<PodcastEpisode> items) {
    final withoutFile = <PodcastEpisode>[];
    for (final item in items) {
      final info = infoFor(item);
      if (info == null || !info.isDone || info.isProtected) {
        withoutFile.add(item);
        continue;
      }
      _aside[info.filePath] = item;
    }
    notifyListeners();
    return withoutFile;
  }

  Future<void> _acquire() async {
    if (_running < maxConcurrent) {
      _running++;
      return;
    }
    final turn = Completer<void>();
    _waiting.add(turn);
    await turn.future;
  }

  /// Deletes the part files of the cache, when no download runs.
  Future<void> _deleteParts() async {
    if (!_tempDirectory.existsSync()) return;
    await for (final entity in _tempDirectory.list()) {
      if (entity is File && entity.path.endsWith('.part')) {
        await entity.delete();
      }
    }
  }

  Future<void> _deleteRow(EpisodeKey key) {
    return (_db.delete(_db.downloads)..where((d) => d.episodeKey.equals(key.value))).go();
  }

  Future<void> _forget(EpisodeKey key) async {
    final info = _byKey.remove(key);
    _interrupted.remove(key);
    notifyListeners();
    // First: a new download of the same episode can write its row just after.
    await _deleteRow(key);
    if (info != null) await File(info.filePath.value).deleteIfThere();
  }

  bool _isHidden(FilePath path) {
    return _aside.containsKey(path) || _deleting.contains(path);
  }

  /// Keeps that the app downloaded the file at [path]. The file is the truth
  /// now: the row of its download goes once the scan has it.
  Future<Result<void, FolderFailure>> _keepDownloaded(
    RootFolder root,
    FilePath path,
  ) async {
    await _feedFiles.addDownloaded(path);
    return _library.scanChanged([?root.showOf(path)]);
  }

  /// Shows the bytes of the download of [key], from time to time.
  OnBytes _progressOf(EpisodeKey key) {
    var lastNotified = DateTime.fromMillisecondsSinceEpoch(0);
    return (received, total) {
      final now = DateTime.now();
      if (now.difference(lastNotified) < _progressInterval) return;
      lastNotified = now;
      final download = _byKey[key];
      if (download == null) return;
      _byKey[key] = download.copyWith(
        receivedBytes: received,
        totalBytes: total,
      );
      notifyListeners();
    };
  }

  /// Hands the slot to the next waiting download, or frees it.
  void _release() {
    if (_waiting.isEmpty) {
      _running--;
      return;
    }
    _waiting.removeFirst().complete();
  }

  /// The steps of [download], from its row to its file in the folder.
  Future<Result<void, DownloadFailure>> _run(
    AudioFetch fetch,
    DateTime createdAt,
  ) async {
    final AudioFetch(:item, :part) = fetch;
    await _stored.keep(item);
    // cancel() deletes the row: nothing writes it after.
    if (fetch.isStopped) return const Ok(null);
    await _db
        .into(_db.downloads)
        .insertOnConflictUpdate(
          DownloadsCompanion.insert(
            createdAt: createdAt,
            episodeKey: item.key.value,
            filePath: part.path,
            status: DownloadStatus.downloading,
          ),
        );
    await _acquire();
    try {
      return await _transfer(fetch);
    } finally {
      _release();
    }
  }

  /// [_run], then the status of the download when it failed.
  Future<void> _runToEnd(
    AudioFetch fetch,
    DateTime createdAt,
  ) async {
    Result<void, DownloadFailure>? result;
    try {
      result = await _run(fetch, createdAt);
    } finally {
      // With no result, a bug stopped it: the user can try again too.
      if (result is! Ok && !fetch.isStopped) {
        _showFailed(fetch.item, result);
        await _setStatus(fetch.item.key, DownloadStatus.failed);
      }
    }
  }

  Future<void> _setStatus(
    EpisodeKey key,
    DownloadStatus status,
  ) {
    return (_db.update(_db.downloads)..where((d) => d.episodeKey.equals(key.value))).write(
      DownloadsCompanion(
        status: Value(status),
      ),
    );
  }

  /// Shows the download of [item] as failed, and logs why.
  void _showFailed(
    PodcastEpisode item,
    Result<void, DownloadFailure>? result,
  ) {
    if (result case Err(:final failure)) {
      debugPrint('Download failed for ${item.episode.audioUrl}: $failure');
    }
    if (_byKey[item.key] case final info?) {
      _byKey[item.key] = info.copyWith(status: DownloadStatus.failed);
      notifyListeners();
    }
  }

  /// Fetches the audio, then copies it into the folder.
  Future<Result<void, DownloadFailure>> _transfer(AudioFetch fetch) async {
    final AudioFetch(:item, :part) = fetch;
    if (await fetch.run(onBytes: _progressOf(item.key)) case Err(
      :final failure,
    )) {
      return Err(AudioNotFetched(failure));
    }
    if (fetch.isStopped) return const Ok(null);
    final root = _library.folder;
    if (root == null) return const Err(AudioNotSaved(FolderMissing('')));
    final saved = switch (await _folders.save(root, item, part)) {
      Err(:final failure) => Err<void, FolderFailure>(failure),
      // Cancelled during the copy: the file must not stay.
      Ok(value: final path) when fetch.isStopped => await _library.deleteFiles([
        path,
      ]),
      Ok(value: final path) => await _keepDownloaded(root, path),
    };
    if (saved case Err(:final failure)) return Err(AudioNotSaved(failure));
    if (fetch.isStopped) return const Ok(null);
    _byKey.remove(item.key);
    await _deleteRow(item.key);
    notifyListeners();
    return const Ok(null);
  }

  /// Tells [_keepAlive] how many downloads run or wait, when it changed.
  void _updateKeepAlive() {
    final count = _fetches.length;
    if (count == _heldFor) return;
    _heldFor = count;
    unawaited(count == 0 ? _keepAlive.release() : _keepAlive.hold(count));
  }
}
