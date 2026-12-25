import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

import '../data/podcast_index_client.dart' show PodcastIndexClient;
import '../data/size_limits.dart';
import '../data/source_failure.dart';
import '../db/database.dart';
import '../local/folder_failure.dart';
import '../local/local_library.dart';
import '../local/podcast_folders.dart';
import '../models/addresses.dart';
import '../models/byte_size.dart';
import '../models/episode.dart';
import '../models/paths.dart';
import '../models/podcast_episode.dart';
import 'download_keep_alive.dart';
import 'stored_feeds.dart';

/// Why an episode is not downloaded.
sealed class DownloadFailure implements Failure {
  const DownloadFailure();

  @override
  String toString() => message;
}

/// The audio is not whole in the cache of the app.
final class AudioNotFetched extends DownloadFailure {
  const AudioNotFetched(this.cause);

  final SourceFailure cause;

  @override
  String get message => cause.message;
}

/// The audio is not in the podcasts folder.
final class AudioNotSaved extends DownloadFailure {
  const AudioNotSaved(this.cause);

  final FolderFailure cause;

  @override
  String get message => cause.message;
}

/// State of one episode's download.
@immutable
class DownloadInfo {
  const DownloadInfo({
    required this.createdAt,
    required this.filePath,
    required this.item,
    required this.status,
    this.receivedBytes = ByteSize.zero,
    this.totalBytes,
  });

  final DateTime createdAt;
  final FilePath filePath;
  final PodcastEpisode item;
  final ByteSize receivedBytes;
  final DownloadStatus status;
  final ByteSize? totalBytes;

  @override
  int get hashCode =>
      Object.hash(item, status, createdAt, filePath, receivedBytes, totalBytes);

  bool get isDone => status == DownloadStatus.done;
  bool get isDownloading => status == DownloadStatus.downloading;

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
  }) => DownloadInfo(
    createdAt: createdAt,
    filePath: filePath,
    item: item,
    receivedBytes: receivedBytes ?? this.receivedBytes,
    status: status ?? this.status,
    totalBytes: totalBytes ?? this.totalBytes,
  );

  /// A value: what the screens compare to know whether to rebuild.
  @override
  bool operator ==(Object other) =>
      other is DownloadInfo &&
      other.item == item &&
      other.status == status &&
      other.createdAt == createdAt &&
      other.filePath == filePath &&
      other.receivedBytes == receivedBytes &&
      other.totalBytes == totalBytes;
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

  final Map<EpisodeKey, _Transfer> _transfers = {};

  /// The count [_keepAlive] knows: the downloads running or waiting.
  int _heldFor = 0;

  int _running = 0;

  /// The number of downloads started: it names their part files.
  int _started = 0;

  final _waiting = Queue<Completer<void>>();

  final DateTime Function() _clock;
  final AppDatabase _db;
  final PodcastFolders _folders;
  final http.Client _http;
  final DownloadKeepAlive _keepAlive;
  final LocalLibrary _library;

  /// The downloaded episodes and their podcasts: rows, kept while
  /// downloading.
  final StoredFeeds _stored;

  /// Where a download is fetched, before its copy into the folder.
  final Directory _tempDirectory;

  /// The running and failed downloads first, then every audio file of the
  /// folder; the newest first in each.
  List<DownloadInfo> get all => [
    ..._byKey.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    ...[
      for (final PhoneFile(:item, :modified, :sizeInBytes) in _library.files)
        if (item.episode.audioUrl.file case final path?)
          DownloadInfo(
            createdAt: modified,
            filePath: path,
            item: item,
            receivedBytes: sizeInBytes,
            status: DownloadStatus.done,
            totalBytes: sizeInBytes,
          ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  ];

  /// The space that the audio files of the folder use.
  ByteSize get totalBytesOnDisk =>
      _library.files.fold(ByteSize.zero, (sum, file) => sum + file.sizeInBytes);

  static Future<void> _deleteIfExists(File file) async {
    try {
      await file.delete();
    } on PathNotFoundException {
      // Already gone: a cancel and the end of its transfer both delete it.
    }
  }

  /// Unique, filesystem-safe name; keeps the audio extension.
  static String _fileName(EpisodeKey key, Episode episode) {
    final hash = sha1.convert(utf8.encode(key.value)).toString();
    final segment = episode.audioUrl.value.pathSegments.lastOrNull ?? '';
    final match = RegExp(r'\.([A-Za-z0-9]{2,4})$').firstMatch(segment);
    return '$hash.${match?.group(1)?.toLowerCase() ?? 'mp3'}';
  }

  /// Stops a download in progress, or forgets a failed one.
  Future<void> cancel(PodcastEpisode item) async {
    _transfers.remove(item.key)?.cancel();
    _updateKeepAlive();
    await _forget(item.key);
  }

  /// Stops or forgets every download of one podcast. The files stay.
  Future<void> cancelAllFor(FeedUrl feedUrl) async {
    for (final info in _byKey.values.toList()) {
      if (info.item.podcast.feedUrl == feedUrl) await cancel(info.item);
    }
  }

  /// Deletes the file of [item] in the folder, and stops or forgets its
  /// download.
  Future<void> delete(PodcastEpisode item) => deleteAll([item]);

  /// Deletes the files of [items] in the folder, and stops or forgets their
  /// downloads.
  Future<void> deleteAll(Iterable<PodcastEpisode> items) async {
    final paths = <FilePath>[];
    for (final item in items) {
      if (_byKey.containsKey(item.key)) await cancel(item);
      final audio = item.episode.audioUrl;
      final file = audio.isFile ? audio : localFileFor(item);
      if (file?.file case final path?) paths.add(path);
    }
    if (paths.isEmpty) return;
    if (await _library.deleteFiles(paths) case Err(:final failure)) {
      debugPrint('Not deleted: $failure');
    }
  }

  @override
  void dispose() {
    _library.removeListener(notifyListeners);
    for (final transfer in _transfers.values) {
      transfer.cancel();
    }
    if (_heldFor > 0) unawaited(_keepAlive.release());
    _http.close();
    super.dispose();
  }

  /// Starts (or retries) downloading [item] into the folder. Completes when
  /// it ends.
  Future<void> download(PodcastEpisode item) async {
    final PodcastEpisode(:episode, :key) = item;
    if (episode.audioUrl.isFile || hasFile(item)) return;
    if (_byKey[key]?.isDownloading ?? false) return;

    // Its own file: a cancelled transfer of the same episode can still write.
    final part = File(
      '${_tempDirectory.path}/${_started++}-${_fileName(key, episode)}.part',
    );
    final createdAt = _clock();
    final transfer = _Transfer();
    _byKey[key] = DownloadInfo(
      createdAt: createdAt,
      filePath: FilePath(part.path),
      item: item,
      status: DownloadStatus.downloading,
    );
    // Before the first await: a cancel must find it.
    _transfers[key] = transfer;
    _updateKeepAlive();
    notifyListeners();
    try {
      await _runToEnd(item, part, transfer, createdAt);
    } finally {
      // After a cancel, a new download can have this key.
      if (identical(_transfers[key], transfer)) _transfers.remove(key);
      _updateKeepAlive();
      await _deleteIfExists(part);
    }
  }

  /// Whether [item] has a file in the folder: a file of the folder itself,
  /// or the file of a feed episode in its linked folder.
  bool hasFile(PodcastEpisode item) =>
      item.episode.audioUrl.isFile || _library.fileOf(item) != null;

  /// The download of [item]: running, failed, or done when it has a file.
  DownloadInfo? infoFor(PodcastEpisode item) {
    if (_byKey[item.key] case final info?) return info;
    final file = item.episode.audioUrl.isFile
        ? item.episode
        : _library.fileOf(item);
    final path = file?.audioUrl.file;
    if (file == null || path == null) return null;
    final size = file.sizeInBytes ?? ByteSize.zero;
    return DownloadInfo(
      createdAt: DateTime.fromMillisecondsSinceEpoch(0),
      filePath: path,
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
  AudioUrl? localFileFor(PodcastEpisode item) =>
      switch (_library.fileOf(item)) {
        final file? => file.audioUrl,
        null => null,
      };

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

  Future<void> _deleteRow(EpisodeKey key) => (_db.delete(
    _db.downloads,
  )..where((d) => d.episodeKey.equals(key.value))).go();

  /// Fetches the audio of [item] into [part], with the progress.
  Future<Result<void, SourceFailure>> _fetch(
    PodcastEpisode item,
    File part,
    _Transfer transfer,
  ) async {
    // Aborted: a silent server does not keep the slot of a cancelled download.
    final request = http.AbortableRequest(
      'GET',
      item.episode.audioUrl.value,
      abortTrigger: transfer.stopped,
    )..headers['User-Agent'] = PodcastIndexClient.userAgent;
    // The library looks at the abort only once connected.
    final opened = openedOf(_http.send(request));
    await Future.any([opened, transfer.stopped]);
    if (transfer.cancelled) return const Ok(null);
    switch (await opened) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final response):
        final written = await answerOf(
          _write(response, part, transfer, item.key),
        );
        return written.mapFailure(AnswerNotRead.new);
    }
  }

  Future<void> _forget(EpisodeKey key) async {
    final info = _byKey.remove(key);
    _interrupted.remove(key);
    notifyListeners();
    // First: a new download of the same episode can write its row just after.
    await _deleteRow(key);
    if (info != null) await _deleteIfExists(File(info.filePath.value));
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
    PodcastEpisode item,
    File part,
    _Transfer transfer,
    DateTime createdAt,
  ) async {
    await _stored.keep(item);
    // cancel() deletes the row: nothing writes it after.
    if (transfer.cancelled) return const Ok(null);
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
      return await _transfer(item, part, transfer);
    } finally {
      _release();
    }
  }

  /// [_run], then the status of [item] when it failed.
  Future<void> _runToEnd(
    PodcastEpisode item,
    File part,
    _Transfer transfer,
    DateTime createdAt,
  ) async {
    Result<void, DownloadFailure>? result;
    try {
      result = await _run(item, part, transfer, createdAt);
    } finally {
      // With no result, a bug stopped it: the user can try again too.
      if (result is! Ok && !transfer.cancelled) {
        _showFailed(item, result);
        await _setStatus(item.key, DownloadStatus.failed);
      }
    }
  }

  Future<void> _setStatus(EpisodeKey key, DownloadStatus status) =>
      (_db.update(_db.downloads)..where((d) => d.episodeKey.equals(key.value)))
          .write(DownloadsCompanion(status: Value(status)));

  /// Shows the download of [item] as failed, and logs why.
  void _showFailed(PodcastEpisode item, Result<void, DownloadFailure>? result) {
    if (result case Err(:final failure)) {
      debugPrint('Download failed for ${item.episode.audioUrl}: $failure');
    }
    if (_byKey[item.key] case final info?) {
      _byKey[item.key] = info.copyWith(status: DownloadStatus.failed);
      notifyListeners();
    }
  }

  /// Fetches [item] into [part], then copies it into the folder.
  Future<Result<void, DownloadFailure>> _transfer(
    PodcastEpisode item,
    File part,
    _Transfer transfer,
  ) async {
    // Cancelled while waiting its turn.
    if (transfer.cancelled) return const Ok(null);
    if (await _fetch(item, part, transfer) case Err(:final failure)) {
      return Err(AudioNotFetched(failure));
    }
    if (transfer.cancelled) return const Ok(null);
    final root = _library.folder;
    if (root == null) return const Err(AudioNotSaved(FolderMissing('')));
    final saved = switch (await _folders.save(root, item, part)) {
      Err(:final failure) => Err<void, FolderFailure>(failure),
      // Cancelled during the copy: the file must not stay.
      Ok(value: final path) when transfer.cancelled =>
        await _library.deleteFiles([path]),
      // The file is the truth now: the row goes once the scan has it.
      Ok(value: final path) => await _library.scanChanged([?root.showOf(path)]),
    };
    if (saved case Err(:final failure)) return Err(AudioNotSaved(failure));
    if (transfer.cancelled) return const Ok(null);
    _byKey.remove(item.key);
    await _deleteRow(item.key);
    notifyListeners();
    return const Ok(null);
  }

  /// Tells [_keepAlive] how many downloads run or wait, when it changed.
  void _updateKeepAlive() {
    final count = _transfers.length;
    if (count == _heldFor) return;
    _heldFor = count;
    unawaited(count == 0 ? _keepAlive.release() : _keepAlive.hold(count));
  }

  /// Writes the body of [response] into [part], with the progress of [key].
  Future<void> _write(
    http.StreamedResponse response,
    File part,
    _Transfer transfer,
    EpisodeKey key,
  ) async {
    await part.parent.create(recursive: true);
    final total = ByteSize.tryParse(response.contentLength);
    var received = 0;
    var lastNotified = DateTime.fromMillisecondsSinceEpoch(0);
    final sink = part.openWrite();
    try {
      await for (final chunk in response.limitedTo(maxAudioBytes.value)) {
        if (transfer.cancelled) break;
        sink.add(chunk);
        received += chunk.length;
        final now = DateTime.now();
        if (now.difference(lastNotified) >= _progressInterval) {
          lastNotified = now;
          if (_byKey[key] case final download?) {
            _byKey[key] = download.copyWith(
              receivedBytes: ByteSize(received),
              totalBytes: total,
            );
            notifyListeners();
          }
        }
      }
    } finally {
      await sink.close();
    }
  }
}

class _Transfer {
  final _stop = Completer<void>();

  bool get cancelled => _stop.isCompleted;

  /// Ends when the download is cancelled.
  Future<void> get stopped => _stop.future;

  void cancel() {
    if (!cancelled) _stop.complete();
  }
}
