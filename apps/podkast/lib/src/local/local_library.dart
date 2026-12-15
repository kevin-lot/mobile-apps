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
import 'folder_access.dart';
import 'folder_preference.dart';
import 'local_scanner.dart';
import 'local_show_store.dart';

export 'folder_preference.dart';

/// Whether the app may read and write the folder that the user picked. [lost]:
/// the access was taken back in the settings of Android.
enum LocalAccess { unknown, granted, lost }

/// The podcasts of a folder of audio files. They are rows like online feeds,
/// so they open in the same screen. Rules: design/podkast/feature/device-folder.md.
class LocalLibrary extends ChangeNotifier with StoredSource {
  LocalLibrary({
    required this._db,
    required this._folderAccess,
    required this._folderPreference,
    required this._scanner,
    this.artworks,
    DateTime Function()? clock,
    this.openMaxAge = MaxAge.device,
    this._history,
    this._onFilesGone,
  }) : _clock = clock ?? DateTime.now,
       stored = StoredFeeds(_db),
       _rows = LocalShowStore(_db, clock: clock);

  LocalAccess _access = LocalAccess.unknown;
  bool _scanning = false;

  /// How many stops started: a stop during [findPicked] cancels it.
  int _stops = 0;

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
  String? _folder;
  final FolderAccess _folderAccess;
  final FolderPreference _folderPreference;

  /// When set, progress saved for files that disappeared from the folder is
  /// forgotten after each successful scan.
  final ListeningHistory? _history;

  AppLifecycleListener? _lifecycle;

  /// Told the audio files that disappeared from the folder (to drop them
  /// from the queue).
  final Future<void> Function(Set<Uri> audioUrls)? _onFilesGone;

  /// The rescan of the whole folder that runs.
  Future<void>? _rescanning;

  final LocalShowStore _rows;

  /// When the whole folder was last scanned: a new show has no date yet.
  DateTime? _scannedAt;

  final LocalScanner _scanner;
  List<PodcastFeed>? _shows;

  /// The stop of [stopUsingFolder] that runs, shared by concurrent callers.
  Future<void>? _stopping;

  LocalAccess get access => _access;

  /// The folder that the user picked, if any; `null` until [init] has run.
  String? get folder => _folder;

  bool get folderMissing => _folderMissing;
  bool get isScanning => _scanning;

  /// The stored shows, `null` before the first scan of the folder.
  List<PodcastFeed>? get shows => _shows;

  /// Whether a save can write in the folder: asked now, because the last scan
  /// can be old.
  Future<bool> canUseFolder() async {
    final folder = _folder;
    if (folder == null || !await _folderAccess.hasAccess(folder)) return false;
    try {
      await _folderAccess.files(folder, folder, recursive: false);
      return true;
    } on LocalFolderMissing {
      return false;
    }
  }

  /// Scans the folder at [path], that the user just picked. The same folder
  /// again only gives its access back: nothing is forgotten.
  Future<void> changeFolder(String path) async {
    if (path != _folder) await _moveTo(path);
    await rescanAfterChange();
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  /// Takes the folder of the access that Android keeps, when the app has none:
  /// the answer of a pick can go with the engine that asked for it.
  Future<void> findPicked() async {
    if (_folder != null || _stopping != null) return;
    final stops = _stops;
    final path = await _folderAccess.grantedFolder();
    // A stop gives this access back: its folder must not come back.
    if (path == null || _folder != null || stops != _stops) return;
    await changeFolder(path);
  }

  /// Loads the folder setting and, with the access, the stored shows, then
  /// scans the folder. Nothing to do before the user picks one.
  Future<void> init() async {
    await loadFolder();
    final folder = _folder;
    if (folder == null) {
      // changeFolder scans the folder that it finds.
      await findPicked();
      return notifyListeners();
    }
    if (await _checkAccess(folder)) await _showStored(folder);
    notifyListeners();
    await rescan();
  }

  /// Loads only the folder setting: [playableUrl] needs it. The playback can
  /// start before the end of [init].
  Future<void> loadFolder() async => _folder ??= await _folderPreference.load();

  @override
  DateTime now() => _clock();

  /// The address that a player opens for the [audio] of an episode.
  Uri playableUrl(Uri audio) {
    final folder = _folder;
    final isInFolder =
        folder != null &&
        audio.isScheme('file') &&
        '$audio'.startsWith(folderUrl(folder));
    return isInFolder ? _folderAccess.urlOf(folder, audio.toFilePath()) : audio;
  }

  /// Rescans the show's folder: only its new or changed files, or all with
  /// [force].
  @override
  Future<void> readSource(Podcast podcast, {required bool force}) =>
      scanShow(podcast.feedUrl, force: force);

  /// Rescans the whole folder, or joins the rescan that runs.
  Future<void> rescan() async {
    if (_folder == null) return;
    await (_rescanning ??= _rescan().whenComplete(() {
      _rescanning = null;
    }));
  }

  /// Rescans the whole folder after the scan that runs: it can have missed the
  /// last change.
  Future<void> rescanAfterChange() async {
    await _settled([?_rescanning]);
    await rescan();
  }

  /// Rescans the whole folder when its last scan is stale.
  Future<void> rescanIfStale() async {
    if (isStale(_scannedAt, openMaxAge, now: now())) await rescan();
  }

  /// Rescans the folder when the app comes back to the foreground, and takes a
  /// folder picked while the app was away.
  void rescanOnResume() {
    _lifecycle ??= AppLifecycleListener(
      onResume: () async {
        await findPicked();
        await rescanIfStale();
      },
    );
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

  /// Gives the access to the folder back to Android, and takes its podcasts out
  /// of the app. The files and the progress stay.
  Future<void> stopUsingFolder() =>
      _stopping ??= _stop().whenComplete(() => _stopping = null);

  Future<bool> _checkAccess(String folder) async {
    final hasAccess = await _folderAccess.hasAccess(folder);
    if (folder == _folder) {
      _access = hasAccess ? LocalAccess.granted : LocalAccess.lost;
    }
    return hasAccess;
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

  /// Forgets the rows of the folder before: the app has no access to it any
  /// more. Only the episode in the player stays.
  Future<void> _moveTo(String? path) async {
    final before = _folder;
    // First: a scan that runs then stores nothing more for the old folder.
    _folder = path;
    _access = path == null ? LocalAccess.unknown : LocalAccess.granted;
    _folderMissing = false;
    _scannedAt = null;
    _shows = null;
    if (before != null) {
      final prefix = folderUrl(before);
      bool inFolder(String feed) => feed.startsWith(prefix);
      final files = await _rows.knownFiles(inFolder);
      await _onFilesGone?.call({
        for (final file in files.values) file.episode.audioUrl,
      });
      await _db.transaction(() => _rows.delete(inFolder, keepInUse: true));
    }
    notifyListeners();
    await _folderPreference.save(path);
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
      while (_folder != null && scanned != _folder) {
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
      if (!await _checkAccess(folder)) throw LocalFolderMissing(folder);
      final known = await _rows.knownFiles(inFolder);
      final shows = await _scanner.scanAll(
        folder,
        known: known,
        onPart: (show) => _storePart(folder, show),
      );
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
      if (folder != _folder) return;
      _scannedAt = now();
      _folderMissing = false;
      await _showStored(folder);
    } on LocalFolderMissing {
      // The folder was renamed, or the access taken back, not a deletion:
      // keep the rows and the history.
      if (folder != _folder) return;
      _shows = const [];
      _scannedAt = null;
      _folderMissing = _access == LocalAccess.granted;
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
        known: force
            ? known.map((path, file) => MapEntry(path, file.outdated))
            : known,
      );
    } on LocalFolderMissing catch (e) {
      throw FeedException('Folder not found: ${e.path}');
    }
    if (folder != _folder) return;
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
    await _showStored(folder);
    notifyListeners();
  }

  /// Waits for the end of [scans]. Their callers have the errors.
  Future<void> _settled(List<Future<void>> scans) async {
    for (final scan in scans) {
      await scan.catchError((Object _) {});
    }
  }

  /// Nothing when the user left [folder] during the read.
  Future<void> _showStored(String folder) async {
    final shows = await _rows.storedShows(folder);
    if (folder == _folder) _shows = shows;
  }

  Future<void> _stop() async {
    _stops++;
    await _moveTo(null);
    await _folderAccess.release();
  }

  /// Keeps what a long scan read so far: the next one reads only the rest, and
  /// the list shows it.
  Future<void> _storePart(String folder, ScannedShow show) async {
    if (folder != _folder) return;
    await _db.transaction(() => _rows.store(show));
    await _showStored(folder);
    notifyListeners();
  }
}
