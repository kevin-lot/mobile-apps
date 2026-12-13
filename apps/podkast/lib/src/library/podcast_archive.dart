/// Saving a whole podcast into the device folder: see [PodcastArchive].
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../local/local_scanner.dart' show audioMimeTypes, savedCoverFile;
import '../models/episode.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import 'downloads.dart';
import 'polite_fetcher.dart';

/// File systems limit a name to 255 bytes.
const _maxNameBytes = 255;

/// An older part file is a leftover: a copy in progress keeps writing to it.
const _partStaleAfter = Duration(minutes: 5);

/// A save in progress, or just ended.
class ArchiveJob {
  ArchiveJob._(this.total, this._session);

  int saved = 0;
  int failed = 0;

  /// Of [failed], those a server refused for asking too much (HTTP 429):
  /// worth saving again later.
  int limited = 0;

  /// Episodes to save (those not in the folder yet).
  final int total;

  /// While a busy server is waited for: when the next try goes.
  DateTime? waitingUntil;

  /// The fetches of this save.
  final FetchSession _session;

  bool get cancelled => _session.cancelled;

  int get handled => saved + failed;
}

/// A one-off copy of a podcast into the device folder, to keep it when its
/// server goes. Layout and rules: design/podkast/feature/save-to-device.md.
class PodcastArchive extends ChangeNotifier {
  PodcastArchive({
    required this._coversDirectory,
    required this._downloads,
    required this._tempDirectory,
    PoliteFetcher? fetcher,
  }) : _fetcher = fetcher ?? PoliteFetcher();

  final _jobs = <Uri, ArchiveJob>{};

  /// Where a cover goes when the folder refuses images: see
  /// `savedCoverFile`.
  final String _coversDirectory;

  final DownloadManager _downloads;
  final PoliteFetcher _fetcher;
  final String _tempDirectory;

  /// Deletes the hidden copies that an app killed during a save left. A
  /// recent one may be a copy in progress; a file it cannot delete stays.
  @visibleForTesting
  static Future<void> deleteParts(Directory folder) async {
    if (!folder.existsSync()) return;
    final staleBefore = DateTime.now().subtract(_partStaleAfter);
    try {
      await for (final entity in folder.list()) {
        final name = entity.path.split('/').last;
        if (entity is! File || !_isPart(name)) continue;
        try {
          if (entity.lastModifiedSync().isAfter(staleBefore)) continue;
          await entity.delete();
        } on FileSystemException catch (e) {
          debugPrint('Part file not deleted: $e');
        }
      }
    } on FileSystemException catch (e) {
      debugPrint('Part files not listed: $e');
    }
  }

  /// `2026-11-25 - Title.mp3`; without a date, `Title.mp3`.
  @visibleForTesting
  static String fileNameFor(Episode episode) {
    final date = switch (episode.publishedAt?.toLocal()) {
      final d? =>
        '${d.year.toString().padLeft(4, '0')}-'
            '${d.month.toString().padLeft(2, '0')}-'
            '${d.day.toString().padLeft(2, '0')} - ',
      null => '',
    };
    final extension = _audioExtension(episode);
    final room = _maxNameBytes - date.length - extension.length;
    return '$date${safeFileName(episode.title, maxBytes: room)}$extension';
  }

  /// Where [podcast] goes under [root].
  static String folderFor(String root, Podcast podcast) =>
      '${_withoutSlash(root)}/${safeFileName(podcast.title)}';

  /// The episodes of [podcast] not in the folder yet.
  static List<Episode> missing(
    String root,
    Podcast podcast,
    List<Episode> episodes,
  ) => [
    for (final (episode, path) in targets(root, podcast, episodes))
      if (!File(path).existsSync()) episode,
  ];

  /// [name] without what file systems refuse (`/ \ : * ? " < > |`, control
  /// characters, trailing dots), at most 100 characters and [maxBytes].
  static String safeFileName(String name, {int maxBytes = _maxNameBytes}) {
    var safe = name
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (safe.length > 100) {
      // Not after the first half of an emoji: it would stay broken.
      final end = _isHighSurrogate(safe.codeUnitAt(99)) ? 99 : 100;
      safe = safe.substring(0, end).trim();
    }
    // File systems count bytes: a CJK character takes 3.
    safe = _cutToBytes(safe, maxBytes);
    safe = safe.replaceFirst(RegExp(r'[. ]+$'), '');
    return safe.isEmpty ? 'Untitled' : safe;
  }

  /// The file each episode goes to, oldest first; two episodes with the
  /// same date and title get " (2)", " (3)".
  static List<(Episode, String)> targets(
    String root,
    Podcast podcast,
    List<Episode> episodes,
  ) {
    final folder = folderFor(root, podcast);
    // Stable: undated episodes keep the feed's order, so names don't move.
    final oldestFirst = [...episodes];
    mergeSort(oldestFirst, compare: _byDate);
    final used = <String>{};
    return [
      for (final episode in oldestFirst)
        (episode, '$folder/${_unique(fileNameFor(episode), used)}'),
    ];
  }

  static String _audioExtension(Episode episode) {
    final fromUrl = _extensionOf(episode.audioUrl.path);
    if (audioMimeTypes.containsKey(fromUrl)) return fromUrl;
    for (final MapEntry(:key, :value) in audioMimeTypes.entries) {
      if (value == episode.mimeType) return key;
    }
    return '.mp3';
  }

  /// Oldest first; undated last, in the feed's order.
  static int _byDate(Episode a, Episode b) {
    return switch ((a.publishedAt, b.publishedAt)) {
      (final da?, final db?) => da.compareTo(db),
      (null, null) => 0,
      (null, _) => 1,
      (_, null) => -1,
    };
  }

  /// Copies [source] to [path] through a hidden file in the same folder:
  /// a copy cut short never has the final name. The scanner skips it.
  static Future<void> _copyInto(File source, String path) async {
    final slash = path.lastIndexOf('/');
    final name = path.substring(slash + 1);
    // Short, and one for each source; an audio extension, because
    // Android's Podcasts/ refuses other files.
    final part = File(
      '${path.substring(0, slash)}/'
      '.${_hash('${source.path}\n$path').substring(0, 16)}'
      '.part${_extensionOf(name)}',
    );
    try {
      await source.copy(part.path);
      await part.rename(path);
    } on FileSystemException {
      if (part.existsSync()) await part.delete();
      rethrow;
    }
  }

  /// [text] without its last characters, to at most [maxBytes] in UTF-8.
  static String _cutToBytes(String text, int maxBytes) {
    var cut = text;
    while (utf8.encode(cut).length > maxBytes) {
      cut = String.fromCharCodes(cut.runes.toList()..removeLast()).trim();
    }
    return cut;
  }

  static String _extensionOf(String path) {
    final name = path.split('/').last;
    final dot = name.lastIndexOf('.');
    return dot <= 0 ? '' : name.substring(dot).toLowerCase();
  }

  static String _hash(String text) =>
      sha1.convert(utf8.encode(text)).toString();

  static bool _isHighSurrogate(int codeUnit) =>
      codeUnit >= 0xD800 && codeUnit <= 0xDBFF;

  static bool _isPart(String name) =>
      name.startsWith('.') && name.contains('.part.');

  static String _unique(String name, Set<String> used) {
    if (used.add(name.toLowerCase())) return name;
    final dot = name.lastIndexOf('.');
    for (var n = 2; ; n++) {
      final suffix = ' ($n)${name.substring(dot)}';
      // The suffix can push a long name past the limit.
      final room = _maxNameBytes - suffix.length;
      final candidate = '${_cutToBytes(name.substring(0, dot), room)}$suffix';
      if (used.add(candidate.toLowerCase())) return candidate;
    }
  }

  static String _withoutSlash(String path) =>
      path.endsWith('/') ? path.substring(0, path.length - 1) : path;

  /// Stops after the episode being saved, or at once while waiting. Tells
  /// the listeners at once: the page shows that it stops.
  void cancel(Podcast podcast) {
    final job = _jobs[podcast.feedUrl];
    if (job == null || job.cancelled) return;
    job._session.cancel();
    notifyListeners();
  }

  /// The save of [podcast] in progress, if any.
  ArchiveJob? jobFor(Podcast podcast) => _jobs[podcast.feedUrl];

  /// Saves the [episodes] of [podcast] not in [root] yet; resolves when
  /// done or cancelled, with the job's counts.
  Future<ArchiveJob> save(
    Podcast podcast,
    List<Episode> episodes, {
    required String root,
  }) async {
    if (_jobs[podcast.feedUrl] case final running?) return running;
    final todo = [
      for (final (episode, path) in targets(root, podcast, episodes))
        if (!File(path).existsSync()) (episode, path),
    ];
    late final ArchiveJob job;
    final session = _fetcher.session(
      onWait: (until) {
        job.waitingUntil = until;
        notifyListeners();
      },
    );
    job = _jobs[podcast.feedUrl] = ArchiveJob._(todo.length, session);
    notifyListeners();
    try {
      // A save fetches for minutes: the screen may go off.
      _downloads.keepAliveFor(job, job.total);
      final folder = Directory(folderFor(root, podcast));
      await folder.create(recursive: true);
      await deleteParts(folder);
      await deleteParts(Directory(_coversDirectory));
      await _saveCover(session, podcast, folder.path);
      for (final (episode, path) in todo) {
        if (job.cancelled) break;
        try {
          await _saveEpisode(session, podcast, episode, path);
          job.saved++;
        } on FetchCancelled {
          break;
        } on Exception catch (e) {
          debugPrint('Saving ${episode.audioUrl} failed: $e');
          job.failed++;
          if (e is HostLimited) job.limited++;
        }
        notifyListeners();
        _downloads.keepAliveFor(job, job.total - job.handled);
      }
    } on FileSystemException catch (e) {
      // The folder itself can't be written: every episode fails.
      debugPrint('Saving ${podcast.title} failed: $e');
      job.failed = job.total - job.saved;
    } finally {
      _downloads.keepAliveFor(job, 0);
      _jobs.remove(podcast.feedUrl);
      notifyListeners();
    }
    return job;
  }

  /// Moves the fetched [temp] file to [path]: a rename when both are on
  /// the same disk, a copy when not. Both are whole or not at all.
  Future<void> _moveInto(File temp, String path) async {
    try {
      await temp.rename(path);
    } on FileSystemException {
      await _copyInto(temp, path);
    }
  }

  /// `cover.jpg`, unless one is there. Android's `Podcasts/` refuses images,
  /// so the app keeps it then. A failure is fine: embedded covers show.
  Future<void> _saveCover(
    FetchSession session,
    Podcast podcast,
    String folder,
  ) async {
    final artwork = podcast.artworkUrl;
    if (artwork == null) return;
    final extension = switch (_extensionOf(artwork.path)) {
      '.png' => '.png',
      '.webp' => '.webp',
      _ => '.jpg',
    };
    final inFolder = File('$folder/cover$extension');
    final inApp = savedCoverFile(_coversDirectory, folder);
    if (inFolder.existsSync() || inApp.existsSync()) return;
    // One for each podcast: two titles can give one folder.
    final key = _hash('${podcast.feedUrl}\n$folder');
    final temp = File('$_tempDirectory/cover-$key.tmp');
    try {
      await temp.parent.create(recursive: true);
      await session.fetchOnce(artwork, temp);
      try {
        await _copyInto(temp, inFolder.path);
      } on FileSystemException {
        await inApp.parent.create(recursive: true);
        await _copyInto(temp, inApp.path);
      }
    } on Exception catch (e) {
      debugPrint('Cover of ${podcast.title} not saved: $e');
    } finally {
      if (temp.existsSync()) await temp.delete();
    }
  }

  Future<void> _saveEpisode(
    FetchSession session,
    Podcast podcast,
    Episode episode,
    String path,
  ) async {
    if (_downloads.localFileFor(PodcastEpisode(podcast, episode))
        case final file?) {
      await _copyInto(File.fromUri(file), path);
      return;
    }
    final key = _hash('${podcast.feedUrl}\n$path');
    final temp = File('$_tempDirectory/archive-$key.tmp');
    try {
      await temp.parent.create(recursive: true);
      await session.fetch(episode.audioUrl, temp);
      await _moveInto(temp, path);
    } on Exception {
      // Never a file cut short in the folder.
      if (File(path).existsSync()) await File(path).delete();
      rethrow;
    } finally {
      if (temp.existsSync()) await temp.delete();
    }
  }
}
