import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import '../data/episode_source.dart';
import '../data/rss_feed.dart';
import '../db/database.dart';
import '../library/podcast_stats.dart';
import '../library/stored_feeds.dart';
import '../models/podcast.dart';
import '../playback/listening_history.dart';
import 'audio_files_permission.dart';
import 'folder_preference.dart';
import 'local_scanner.dart';
import 'local_show_store.dart';

export 'audio_files_permission.dart';
export 'folder_preference.dart';

/// The podcasts of a folder of audio files. They are rows like online feeds,
/// so they open in the same screen. Rules: design/podkast/feature/device-folder.md.
class LocalLibrary extends ChangeNotifier implements EpisodeSource {
  LocalLibrary({
    required this._db,
    required this._folderPreference,
    required this._permission,
    required this._scanner,
    DateTime Function()? clock,
    this._defaultFolder = defaultPodcastsFolder,
    this._history,
    this._onFilesGone,
  }) : _stored = StoredFeeds(_db),
       _rows = LocalShowStore(_db, clock: clock);

  LocalAccess _access = LocalAccess.unknown;
  bool _scanning = false;
  bool _folderMissing = false;

  /// Single-show scans in flight, shared by concurrent callers.
  final _inFlight = <Uri, Future<void>>{};

  final AppDatabase _db;
  final String Function() _defaultFolder;
  String? _folder;
  final FolderPreference _folderPreference;

  /// When set, progress saved for files that disappeared from the folder is
  /// forgotten after each successful scan.
  final ListeningHistory? _history;

  AppLifecycleListener? _lifecycle;

  /// Told the audio files that disappeared from the folder (to drop them
  /// from the queue).
  final Future<void> Function(Set<Uri> audioUrls)? _onFilesGone;

  final AudioFilesPermission _permission;
  final LocalShowStore _rows;
  final LocalScanner _scanner;
  List<PodcastFeed>? _shows;
  final StoredFeeds _stored;

  LocalAccess get access => _access;

  /// The scanned folder; `null` until [init] has run.
  String? get folder => _folder;

  bool get folderMissing => _folderMissing;
  bool get isScanning => _scanning;

  /// The stored shows, `null` before the first scan of the folder.
  List<PodcastFeed>? get shows => _shows;

  Future<void> changeFolder(String path) async {
    if (_folder case final old?) {
      final prefix = folderUrl(old);
      // Its files are still there: what's queued or playing stays.
      await _db.transaction(
        () => _rows.delete((feed) => feed.startsWith(prefix), keepInUse: true),
      );
    }
    _folder = path;
    _shows = null;
    notifyListeners();
    await _folderPreference.save(path);
    await rescan();
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  /// Loads the folder setting and, if access is already granted, the stored
  /// shows, then scans the folder.
  Future<void> init() async {
    final folder = _folder = await _folderPreference.load() ?? _defaultFolder();
    _access = await _permission.check();
    if (_access != LocalAccess.granted) return notifyListeners();
    _shows = await _rows.storedShows(folder);
    notifyListeners();
    await rescan();
  }

  /// Rescans the show's folder: only its new or changed files, or all with
  /// [force].
  @override
  Future<void> refresh(Podcast podcast, {bool force = false}) =>
      scanShow(podcast.feedUrl, force: force);

  Future<void> requestAccess() async {
    _access = _access == LocalAccess.permanentlyDenied
        ? await _accessFromSettings()
        : await _permission.request();
    notifyListeners();
    if (_access == LocalAccess.granted) await rescan();
  }

  /// Rescans the whole folder.
  Future<void> rescan() async {
    final folder = _folder;
    if (folder == null || _access != LocalAccess.granted || _scanning) return;
    _scanning = true;
    notifyListeners();
    try {
      final prefix = folderUrl(folder);
      bool inFolder(String feed) => feed.startsWith(prefix);
      final known = await _rows.knownFiles(inFolder);
      final shows = await _scanner.scanAll(folder, known: known);
      await _db.transaction(() async {
        for (final show in shows) {
          await _rows.store(show);
        }
        final found = {for (final s in shows) s.podcast.feedUrl.toString()};
        await _rows.delete((feed) => inFolder(feed) && !found.contains(feed));
      });
      await _forgetGone(found: shows, inFeed: inFolder, known: known);
      _shows = await _rows.storedShows(folder);
      _folderMissing = false;
    } on LocalFolderMissing {
      // Possibly an unmounted card or a revoked permission, not a deletion:
      // keep the rows and the history.
      _shows = const [];
      _folderMissing = true;
    } finally {
      _scanning = false;
      notifyListeners();
    }
  }

  /// Rescans the folder each time the app comes back to the foreground.
  void rescanOnResume() {
    _lifecycle ??= AppLifecycleListener(onResume: rescan);
  }

  /// Scans one show's folder and stores it. With [force], reads all its files,
  /// after the scan in flight: that one can store what it knew.
  Future<void> scanShow(Uri feedUrl, {bool force = false}) {
    final running = _inFlight[feedUrl];
    if (running != null && !force) return running;
    final scan = _scanShow(feedUrl, after: running, force: force);
    _inFlight[feedUrl] = scan;
    return scan.whenComplete(() {
      if (identical(_inFlight[feedUrl], scan)) _inFlight.remove(feedUrl);
    });
  }

  @override
  Stream<PodcastFeed?> watch(Podcast podcast) => _stored.watch(podcast.feedUrl);

  @override
  Stream<PodcastStats> watchStats(Podcast podcast) =>
      _stored.watchStats(podcast.feedUrl);

  /// Opens the settings: the user may come back having granted the access.
  Future<LocalAccess> _accessFromSettings() async {
    await _permission.openSettings();
    return _permission.check();
  }

  /// Forgets the progress of files the scan did not find, and tells
  /// [_onFilesGone] those it had stored.
  Future<void> _forgetGone({
    required List<ScannedShow> found,
    required bool Function(String feedUrl) inFeed,
    required KnownFiles known,
  }) async {
    final present = {
      for (final show in found)
        for (final file in show.files) file.path,
    };
    await _history?.forgetWhere(
      (feed, guid) => inFeed(feed) && !present.contains(guid),
    );
    final gone = {
      for (final file in known.values)
        if (!present.contains(file.path)) file.episode.audioUrl,
    };
    if (gone.isNotEmpty) await _onFilesGone?.call(gone);
  }

  Future<void> _scanShow(
    Uri feedUrl, {
    required Future<void>? after,
    required bool force,
  }) async {
    await after?.catchError((Object _) {});
    final folder = _folder;
    if (folder == null || !feedUrl.isScheme('file')) {
      throw FeedException('Not a local podcast: $feedUrl');
    }
    final url = feedUrl.toString();
    final known = await _rows.knownFiles((feed) => feed == url);
    final ScannedShow show;
    try {
      show = await _scanner.scanShow(
        folder,
        feedUrl.toFilePath(),
        known: force ? const {} : known,
      );
    } on LocalFolderMissing catch (e) {
      throw FeedException('Folder not found: ${e.path}');
    }
    // The scanner names the show from the folder: same URL, normalized.
    final stored = show.podcast.feedUrl.toString();
    if (!await _db.transaction(() => _rows.store(show))) return;
    await _forgetGone(
      found: [show],
      inFeed: (feed) => feed == stored,
      known: known,
    );
    _shows = await _rows.storedShows(folder);
    notifyListeners();
  }
}
