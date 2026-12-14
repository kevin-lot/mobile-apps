import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;

import '../data/rss_feed.dart';
import '../db/database.dart';
import '../library/artworks.dart';
import '../library/freshness.dart';
import '../library/stored_feeds.dart';
import '../library/stored_source.dart';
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
class LocalLibrary extends ChangeNotifier with StoredSource {
  LocalLibrary({
    required this._db,
    required this._folderPreference,
    required this._permission,
    required this._scanner,
    this.artworks,
    DateTime Function()? clock,
    this.openMaxAge = MaxAge.device,
    this._defaultFolder = defaultPodcastsFolder,
    this._history,
    this._onFilesGone,
  }) : _clock = clock ?? DateTime.now,
       stored = StoredFeeds(_db),
       _rows = LocalShowStore(_db, clock: clock);

  LocalAccess _access = LocalAccess.unknown;
  bool _scanning = false;
  bool _folderMissing = false;

  /// Single-show scans in flight, shared by concurrent callers.
  final _inFlight = <Uri, Future<void>>{};

  @override
  final Artworks? artworks;

  /// Also the age from which a return to the app rescans the folder.
  @override
  final Duration openMaxAge;

  @override
  final StoredFeeds stored;

  final DateTime Function() _clock;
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

  /// The rescan of the whole folder that runs.
  Future<void>? _rescanning;

  final LocalShowStore _rows;

  /// When the whole folder was last scanned: a new show has no date yet.
  DateTime? _scannedAt;

  final LocalScanner _scanner;
  List<PodcastFeed>? _shows;

  LocalAccess get access => _access;

  /// The scanned folder; `null` until [init] has run.
  String? get folder => _folder;

  bool get folderMissing => _folderMissing;
  bool get isScanning => _scanning;

  /// The stored shows, `null` before the first scan of the folder.
  List<PodcastFeed>? get shows => _shows;

  /// The same folder again only gives the access to its images: nothing is
  /// forgotten. A scan that runs does not have this access.
  Future<void> changeFolder(String path) async {
    final before = _folder;
    if (path == before) {
      await _settled([?_rescanning]);
      return rescan();
    }
    // First: a scan that runs then stores nothing more for the old folder.
    _folder = path;
    if (before case final old?) {
      final prefix = folderUrl(old);
      // Its files are still there: what's queued or playing stays.
      await _db.transaction(
        () => _rows.delete((feed) => feed.startsWith(prefix), keepInUse: true),
      );
    }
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

  @override
  DateTime now() => _clock();

  /// Rescans the show's folder: only its new or changed files, or all with
  /// [force].
  @override
  Future<void> readSource(Podcast podcast, {required bool force}) =>
      scanShow(podcast.feedUrl, force: force);

  Future<void> requestAccess() async {
    _access = _access == LocalAccess.permanentlyDenied
        ? await _accessFromSettings()
        : await _permission.request();
    notifyListeners();
    if (_access == LocalAccess.granted) await rescan();
  }

  /// Rescans the whole folder, or joins the rescan that runs.
  Future<void> rescan() async {
    if (_folder == null || _access != LocalAccess.granted) return;
    await (_rescanning ??= _rescan().whenComplete(() {
      _rescanning = null;
    }));
  }

  /// Rescans the whole folder when its last scan is stale.
  Future<void> rescanIfStale() async {
    if (isStale(_scannedAt, openMaxAge, now: now())) await rescan();
  }

  /// Rescans the folder when the app comes back to the foreground.
  void rescanOnResume() {
    _lifecycle ??= AppLifecycleListener(onResume: rescanIfStale);
  }

  /// Scans one show's folder and stores it. With [force], reads all its files,
  /// after the scans in flight: they can store what they knew.
  Future<void> scanShow(Uri feedUrl, {bool force = false}) {
    final running = _inFlight[feedUrl];
    if (running != null && !force) return running;
    final scan = _scanShow(
      feedUrl,
      after: [?running, if (force) ?_rescanning],
      force: force,
    );
    _inFlight[feedUrl] = scan;
    return scan.whenComplete(() {
      if (identical(_inFlight[feedUrl], scan)) _inFlight.remove(feedUrl);
    });
  }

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

  /// [shows] are fresh. Their images are files: checking them costs nothing.
  Future<void> _noteRead(List<ScannedShow> shows) async {
    final urls = [for (final show in shows) show.podcast.feedUrl];
    await stored.markScanned(urls, now());
    await checkArtworks(urls, force: true);
  }

  Future<void> _rescan() async {
    _scanning = true;
    notifyListeners();
    try {
      // They can store a newer state than the one this scan would know.
      await _settled([..._inFlight.values]);
      String? scanned;
      // Again when the user picks another folder during the scan.
      while (scanned != _folder) {
        scanned = _folder;
        await _scanFolder(scanned!);
      }
    } finally {
      _scanning = false;
      notifyListeners();
    }
  }

  Future<void> _scanFolder(String folder) async {
    final prefix = folderUrl(folder);
    bool inFolder(String feed) => feed.startsWith(prefix);
    try {
      final known = await _rows.knownFiles(inFolder);
      final shows = await _scanner.scanAll(folder, known: known);
      if (folder != _folder) return;
      await _db.transaction(() async {
        for (final show in shows) {
          await _rows.store(show);
        }
        final found = {for (final s in shows) s.podcast.feedUrl.toString()};
        await _rows.delete((feed) => inFolder(feed) && !found.contains(feed));
      });
      await _forgetGone(found: shows, inFeed: inFolder, known: known);
      await _noteRead(shows);
      _scannedAt = now();
      _shows = await _rows.storedShows(folder);
      _folderMissing = false;
    } on LocalFolderMissing {
      // Possibly an unmounted card or a revoked permission, not a deletion:
      // keep the rows and the history.
      _shows = const [];
      _scannedAt = null;
      _folderMissing = true;
    }
  }

  Future<void> _scanShow(
    Uri feedUrl, {
    required List<Future<void>> after,
    required bool force,
  }) async {
    await _settled(after);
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
    final changed = await _db.transaction(() => _rows.store(show));
    await _noteRead([show]);
    if (!changed) return;
    await _forgetGone(
      found: [show],
      inFeed: (feed) => feed == stored,
      known: known,
    );
    _shows = await _rows.storedShows(folder);
    notifyListeners();
  }

  /// Waits for the end of [scans]. Their callers have the errors.
  Future<void> _settled(List<Future<void>> scans) async {
    for (final scan in scans) {
      await scan.catchError((Object _) {});
    }
  }
}
