/// Saving a whole podcast into the device folder: see [PodcastArchive].
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../local/folder_access.dart';
import '../local/local_scanner.dart'
    show LocalFolderMissing, audioMimeTypes, savedCoverFile;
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

  /// Episodes to save: those not in the folder yet, once it is read.
  int total;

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
    required this._folder,
    required this._tempDirectory,
    PoliteFetcher? fetcher,
  }) : _fetcher = fetcher ?? PoliteFetcher();

  final _jobs = <Uri, ArchiveJob>{};

  /// Where a cover goes when the folder refuses images: see
  /// `savedCoverFile`.
  final String _coversDirectory;

  final DownloadManager _downloads;
  final PoliteFetcher _fetcher;
  final FolderAccess _folder;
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
    final part = File('${File(path).parent.path}/${_partFor(source, path)}');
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

  /// A name in a folder, where `A.mp3` and `a.mp3` are the same file.
  static String _nameKey(String path) => path.split('/').last.toLowerCase();

  static Set<String> _namesOf(List<FolderFile> files) => {
    for (final file in files) _nameKey(file.path),
  };

  /// The hidden file of a copy: a short name, one for each source. The same
  /// extension, because Android adds one to a name that has another type.
  static String _partFor(File source, String path) =>
      '.${_hash('${source.path}\n$path').substring(0, 16)}'
      '.part${_extensionOf(path)}';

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

  /// The episodes of [podcast] not in the folder yet.
  Future<List<Episode>> missing(
    String root,
    Podcast podcast,
    List<Episode> episodes,
  ) async {
    final there = _namesOf(await _filesOf(root, podcast));
    return [
      for (final (episode, path) in targets(root, podcast, episodes))
        if (!there.contains(_nameKey(path))) episode,
    ];
  }

  /// Saves the [episodes] of [podcast] not in [root] yet; resolves when
  /// done or cancelled, with the job's counts.
  Future<ArchiveJob> save(
    Podcast podcast,
    List<Episode> episodes, {
    required String root,
  }) async {
    if (_jobs[podcast.feedUrl] case final running?) return running;
    late final ArchiveJob job;
    final session = _fetcher.session(
      onWait: (until) {
        job.waitingUntil = until;
        notifyListeners();
      },
    );
    job = _jobs[podcast.feedUrl] = ArchiveJob._(episodes.length, session);
    notifyListeners();
    try {
      final files = await _filesOf(root, podcast);
      final there = _namesOf(files);
      final todo = [
        for (final (episode, path) in targets(root, podcast, episodes))
          if (!there.contains(_nameKey(path))) (episode, path),
      ];
      job.total = todo.length;
      notifyListeners();
      // A save fetches for minutes: the screen may go off.
      _downloads.keepAliveFor(job, job.total);
      await deleteParts(Directory(_coversDirectory));
      await _deleteFolderParts(root, files);
      await _saveCover(session, podcast, root: root, there: there);
      for (final (episode, path) in todo) {
        if (job.cancelled) break;
        try {
          await _saveEpisode(session, podcast, episode, path, root: root);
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
    } on Exception catch (e) {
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

  /// Copies [source] to [path] in the podcasts folder, through a hidden file.
  Future<void> _copyToFolder(
    File source,
    String path, {
    required String root,
  }) => _folder.save(source, path, part: _partFor(source, path), root: root);

  /// Deletes the hidden copies among [files] that a killed save left. A file
  /// that it cannot delete stays.
  Future<void> _deleteFolderParts(String root, List<FolderFile> files) async {
    final staleBefore = DateTime.now().subtract(_partStaleAfter);
    for (final file in files) {
      if (!_isPart(file.path.split('/').last)) continue;
      if (file.modified.isAfter(staleBefore)) continue;
      try {
        await _folder.delete(root, file.path);
      } on Exception catch (e) {
        debugPrint('Part file not deleted: $e');
      }
    }
  }

  /// What the folder of [podcast] has: nothing before its first save.
  Future<List<FolderFile>> _filesOf(String root, Podcast podcast) async {
    final path = folderFor(root, podcast);
    try {
      return await _folder.files(root, path, recursive: false);
    } on LocalFolderMissing {
      return const [];
    }
  }

  /// `cover.jpg`, unless one is [there]. The app keeps it when the folder
  /// refuses it. A failure is fine: embedded covers show.
  Future<void> _saveCover(
    FetchSession session,
    Podcast podcast, {
    required String root,
    required Set<String> there,
  }) async {
    final artwork = podcast.artworkUrl;
    if (artwork == null) return;
    final extension = switch (_extensionOf(artwork.path)) {
      '.png' => '.png',
      '.webp' => '.webp',
      _ => '.jpg',
    };
    final folder = folderFor(root, podcast);
    final inFolder = '$folder/cover$extension';
    final inApp = savedCoverFile(_coversDirectory, folder);
    if (there.contains(_nameKey(inFolder)) || inApp.existsSync()) return;
    // One for each podcast: two titles can give one folder.
    final key = _hash('${podcast.feedUrl}\n$folder');
    final temp = File('$_tempDirectory/cover-$key.tmp');
    try {
      await temp.parent.create(recursive: true);
      await session.fetchOnce(artwork, temp);
      try {
        await _copyToFolder(temp, inFolder, root: root);
      } on Exception catch (e) {
        debugPrint('The folder refused the cover: $e');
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
    String path, {
    required String root,
  }) async {
    if (_downloads.localFileFor(PodcastEpisode(podcast, episode))
        case final file?) {
      await _copyToFolder(File.fromUri(file), path, root: root);
      return;
    }
    final key = _hash('${podcast.feedUrl}\n$path');
    final temp = File('$_tempDirectory/archive-$key.tmp');
    try {
      await temp.parent.create(recursive: true);
      await session.fetch(episode.audioUrl, temp);
      await _copyToFolder(temp, path, root: root);
    } finally {
      if (temp.existsSync()) await temp.delete();
    }
  }
}
