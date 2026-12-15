import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/http_client.dart';
import '../data/podcast_index_client.dart' show PodcastIndexClient;
import '../db/database.dart';
import '../models/episode.dart';
import '../models/podcast_episode.dart';
import 'download_keep_alive.dart';
import 'stored_feeds.dart';

/// State of one episode's download.
@immutable
class DownloadInfo {
  const DownloadInfo({
    required this.createdAt,
    required this.filePath,
    required this.item,
    required this.status,
    this.receivedBytes = 0,
    this.totalBytes,
  });

  final DateTime createdAt;
  final String filePath;
  final PodcastEpisode item;
  final int receivedBytes;
  final DownloadStatus status;
  final int? totalBytes;

  @override
  int get hashCode =>
      Object.hash(item, status, createdAt, filePath, receivedBytes, totalBytes);

  bool get isDone => status == DownloadStatus.done;
  bool get isDownloading => status == DownloadStatus.downloading;

  /// Between 0 and 1, when the server sent the size.
  double? get progress {
    final total = totalBytes;
    if (total == null || total <= 0) return null;
    return (receivedBytes / total).clamp(0.0, 1.0);
  }

  DownloadInfo copyWith({
    int? receivedBytes,
    DownloadStatus? status,
    int? totalBytes,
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

/// Saves episodes for offline listening. A `<name>.part` file is renamed when
/// complete, so a file under its final name is always whole.
class DownloadManager extends ChangeNotifier {
  DownloadManager({
    required this._db,
    required this._directory,
    DateTime Function()? clock,
    http.Client? httpClient,
    DownloadKeepAlive? keepAlive,
  }) : _clock = clock ?? DateTime.now,
       _http = httpClient ?? newHttpClient(),
       _keepAlive = keepAlive ?? const NoDownloadKeepAlive(),
       _stored = StoredFeeds(_db);

  /// Transfers at once; the other downloads wait their turn (shown as
  /// downloading, at 0 %).
  static const maxConcurrent = 3;

  /// Notifies listeners at most this often while bytes arrive.
  static const _progressInterval = Duration(milliseconds: 250);

  final Map<EpisodeKey, DownloadInfo> _byKey = {};
  final Map<EpisodeKey, _Transfer> _transfers = {};

  /// The count [_keepAlive] knows: the downloads running or waiting, and
  /// the other work.
  int _heldFor = 0;

  /// Episodes that other work, such as a save, still fetches, by owner.
  final _otherEpisodes = <Object, int>{};

  int _running = 0;
  final _waiting = Queue<Completer<void>>();

  final DateTime Function() _clock;
  final AppDatabase _db;
  final String _directory;
  final http.Client _http;
  final DownloadKeepAlive _keepAlive;

  /// The downloaded episodes and their podcasts: rows, kept while
  /// downloaded.
  final StoredFeeds _stored;

  /// Every download (done, in progress or failed), most recent first.
  List<DownloadInfo> get all =>
      _byKey.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Where the files are saved.
  String get directory => _directory;

  /// Bytes used on disk by finished downloads.
  int get totalBytesOnDisk => _byKey.values
      .where((d) => d.isDone)
      .fold(0, (sum, d) => sum + (d.totalBytes ?? d.receivedBytes));

  static Future<void> _deleteIfExists(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  /// Unique, filesystem-safe name; keeps the audio extension for players.
  static String _fileName(EpisodeKey key, Episode episode) {
    final hash = sha1.convert(utf8.encode(key)).toString();
    final segment = episode.audioUrl.pathSegments.lastOrNull ?? '';
    final match = RegExp(r'\.([A-Za-z0-9]{2,4})$').firstMatch(segment);
    return '$hash.${match?.group(1)?.toLowerCase() ?? 'mp3'}';
  }

  /// Stops a download in progress and forgets it.
  Future<void> cancel(PodcastEpisode item) async {
    _transfers[item.key]?.cancelled = true;
    await _forget(item.key);
  }

  /// Deletes a downloaded (or failed) episode's file and record.
  Future<void> delete(PodcastEpisode item) => cancel(item);

  /// Deletes (or cancels) every download of one podcast.
  Future<void> deleteAllFor(Uri feedUrl) async {
    for (final info in forPodcast(feedUrl)) {
      await delete(info.item);
    }
  }

  /// Deletes the files that no download row points to. After a restore, the
  /// newer downloads have a file but no row.
  Future<void> deleteUnlisted() async {
    final directory = Directory(_directory);
    if (!await directory.exists()) return;
    final rows = await _db.select(_db.downloads).get();
    final kept = {
      for (final row in rows) ...[row.filePath, '${row.filePath}.part'],
    };
    await for (final entity in directory.list()) {
      if (entity is File && !kept.contains(entity.path)) await entity.delete();
    }
  }

  @override
  void dispose() {
    for (final transfer in _transfers.values) {
      transfer.cancelled = true;
    }
    if (_heldFor > 0) unawaited(_keepAlive.release());
    _http.close();
    super.dispose();
  }

  /// Starts (or retries) downloading [item]. Completes when it ends.
  Future<void> download(PodcastEpisode item) async {
    final PodcastEpisode(:episode, :key) = item;
    final current = _byKey[key];
    if (current != null && (current.isDone || current.isDownloading)) return;

    final path = '$_directory/${_fileName(key, episode)}';
    final part = File('$path.part');
    final createdAt = _clock();
    _byKey[key] = DownloadInfo(
      createdAt: createdAt,
      filePath: path,
      item: item,
      status: DownloadStatus.downloading,
    );
    notifyListeners();
    await _stored.keep(item);
    await _db
        .into(_db.downloads)
        .insertOnConflictUpdate(
          DownloadsCompanion.insert(
            createdAt: createdAt,
            episodeKey: key,
            filePath: path,
            status: DownloadStatus.downloading,
          ),
        );

    final transfer = _Transfer();
    _transfers[key] = transfer;
    _updateKeepAlive();
    await _acquire();
    try {
      // Cancelled while waiting its turn.
      if (transfer.cancelled) return;
      final request = http.Request('GET', episode.audioUrl)
        ..headers['User-Agent'] = PodcastIndexClient.userAgent;
      final response = await _http.send(request);
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      await part.parent.create(recursive: true);
      final total = response.contentLength;
      var received = 0;
      var lastNotified = DateTime.fromMillisecondsSinceEpoch(0);
      final sink = part.openWrite();
      try {
        await for (final chunk in response.limitedTo(maxAudioBytes)) {
          if (transfer.cancelled) break;
          sink.add(chunk);
          received += chunk.length;
          final now = DateTime.now();
          if (now.difference(lastNotified) >= _progressInterval) {
            lastNotified = now;
            _byKey[key] = _byKey[key]!.copyWith(
              receivedBytes: received,
              totalBytes: total,
            );
            notifyListeners();
          }
        }
      } finally {
        await sink.close();
      }
      if (transfer.cancelled) {
        // cancel() deleted it already, unless the sink created it after.
        await _deleteIfExists(part.path);
        return;
      }

      await part.rename(path);
      _byKey[key] = _byKey[key]!.copyWith(
        receivedBytes: received,
        status: DownloadStatus.done,
        totalBytes: total ?? received,
      );
      notifyListeners();
      await (_db.update(
        _db.downloads,
      )..where((d) => d.episodeKey.equals(key))).write(
        DownloadsCompanion(
          receivedBytes: Value(received),
          status: const Value(DownloadStatus.done),
          totalBytes: Value(total ?? received),
        ),
      );
    } on Exception catch (e) {
      if (transfer.cancelled) return;
      debugPrint('Download failed for ${episode.audioUrl}: $e');
      await _deleteIfExists(part.path);
      if (_byKey[key] case final info?) {
        _byKey[key] = info.copyWith(status: DownloadStatus.failed);
        notifyListeners();
      }
      await _setStatus(key, DownloadStatus.failed);
    } finally {
      _transfers.remove(key);
      _updateKeepAlive();
      _release();
    }
  }

  /// The downloads of one podcast.
  List<DownloadInfo> forPodcast(Uri feedUrl) =>
      all.where((d) => d.item.podcast.feedUrl == feedUrl).toList();

  DownloadInfo? infoFor(PodcastEpisode item) => _byKey[item.key];

  /// Holds the download service for the [episodes] that [owner], such as a
  /// save, still fetches. 0 ends the hold of [owner].
  void keepAliveFor(Object owner, int episodes) {
    if (episodes == 0) {
      _otherEpisodes.remove(owner);
      _updateKeepAlive();
      return;
    }
    _otherEpisodes[owner] = episodes;
    _updateKeepAlive();
  }

  /// Loads downloads; ones cut short by the app closing become failed, and
  /// finished ones whose file disappeared are forgotten.
  Future<void> load() async {
    // Nothing runs yet: a service that a destroyed engine held must stop.
    unawaited(_keepAlive.release());
    final rows = await _db.select(_db.downloads).get();
    final items = await _stored.itemsOf([
      for (final row in rows) EpisodeKey.stored(row.episodeKey),
    ]);
    _byKey.clear();
    for (final row in rows) {
      final key = EpisodeKey.stored(row.episodeKey);
      final item = items[key];
      if (item == null) {
        // Never removed while downloaded: left alone, not shown.
        debugPrint('Downloads: no episode for $key');
        continue;
      }
      var status = row.status;
      if (status == DownloadStatus.done && !File(row.filePath).existsSync()) {
        await _deleteRow(key);
        continue;
      }
      if (status == DownloadStatus.downloading) {
        status = DownloadStatus.failed;
        await _deleteIfExists('${row.filePath}.part');
        await _setStatus(key, status);
      }
      _byKey[key] = DownloadInfo(
        createdAt: row.createdAt,
        filePath: row.filePath,
        item: item,
        receivedBytes: row.receivedBytes,
        status: status,
        totalBytes: row.totalBytes,
      );
    }
    notifyListeners();
  }

  /// The downloaded file to play instead of streaming, if complete.
  Uri? localFileFor(PodcastEpisode item) {
    final info = infoFor(item);
    return info != null && info.isDone ? Uri.file(info.filePath) : null;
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

  Future<void> _deleteRow(EpisodeKey key) =>
      (_db.delete(_db.downloads)..where((d) => d.episodeKey.equals(key))).go();

  Future<void> _forget(EpisodeKey key) async {
    final info = _byKey.remove(key);
    notifyListeners();
    if (info != null) {
      await _deleteIfExists('${info.filePath}.part');
      await _deleteIfExists(info.filePath);
    }
    await _deleteRow(key);
  }

  /// Hands the slot to the next waiting download, or frees it.
  void _release() {
    if (_waiting.isEmpty) {
      _running--;
      return;
    }
    _waiting.removeFirst().complete();
  }

  Future<void> _setStatus(EpisodeKey key, DownloadStatus status) =>
      (_db.update(_db.downloads)..where((d) => d.episodeKey.equals(key))).write(
        DownloadsCompanion(status: Value(status)),
      );

  /// Tells [_keepAlive] how many downloads run or wait, when it changed.
  void _updateKeepAlive() {
    final count = _otherEpisodes.values.fold(
      _transfers.length,
      (sum, episodes) => sum + episodes,
    );
    if (count == _heldFor) return;
    _heldFor = count;
    unawaited(count == 0 ? _keepAlive.release() : _keepAlive.hold(count));
  }
}

class _Transfer {
  bool cancelled = false;
}
