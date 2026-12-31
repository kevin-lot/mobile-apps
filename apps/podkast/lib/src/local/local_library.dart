import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../data/episode_source.dart';
import '../data/rss_feed.dart';
import '../db/database.dart';
import '../library/artworks.dart';
import '../library/freshness.dart';
import '../library/stored_feeds.dart';
import '../library/stored_source.dart';
import '../models/addresses.dart';
import '../models/byte_size.dart';
import '../models/episode.dart';
import '../models/ids.dart';
import '../models/paths.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import '../playback/listening_history.dart';
import '../shared_run.dart';
import 'folder_access.dart';
import 'folder_failure.dart';
import 'folder_names.dart';
import 'folder_preference.dart';
import 'local_scanner.dart';
import 'local_show_store.dart';

export 'folder_preference.dart';

/// An audio file of the folder, as the episode of its show.
extension type const PhoneFile._(
  ({PodcastEpisode item, DateTime modified, ByteSize sizeInBytes}) _value,
) {
  const PhoneFile({
    required PodcastEpisode item,
    required DateTime modified,
    required ByteSize sizeInBytes,
  }) : this._((item: item, modified: modified, sizeInBytes: sizeInBytes));

  PodcastEpisode get item {
    return _value.item;
  }

  DateTime get modified {
    return _value.modified;
  }

  ByteSize get sizeInBytes {
    return _value.sizeInBytes;
  }
}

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
  final _inFlight = <FolderUrl, Future<Result<void, FolderFailure>>>{};

  /// The rescan of the whole folder.
  final _rescanning = SharedRun<void>();

  /// The stop of [stopUsingFolder].
  final _stopping = SharedRun<void>();

  /// What the scans read of each file: its date and size.
  KnownFiles _known = const KnownFiles.none();

  /// The feed that `.podkast.json` names in each folder: see [folderOf].
  Map<FolderUrl, FeedUrl> _links = const {};

  @override
  final Artworks? artworks;

  /// Also the age from which a return to the app rescans the folder.
  @override
  final Duration openMaxAge;

  @override
  final StoredFeeds stored;

  final DateTime Function() _clock;
  final AppDatabase _db;

  /// The files of each show, by lower-case name: see [fileOf].
  Map<FolderUrl, Map<FileKey, Episode>>? _filesByName;

  RootFolder? _folder;
  final FolderAccess _folderAccess;
  final FolderPreference _folderPreference;

  /// When set, progress saved for files that disappeared from the folder is
  /// forgotten after each successful scan.
  final ListeningHistory? _history;

  /// [linkedFolders], until [_links] changes.
  Map<FeedUrl, FolderUrl>? _linked;

  /// The links that downloads wrote during the full scan that runs: it listed
  /// the folder before them.
  Map<FolderUrl, FeedUrl>? _linksDuringScan;

  /// Told the audio files that disappeared from the folder (to drop them
  /// from the queue).
  final Future<void> Function(Set<AudioUrl> audioUrls)? _onFilesGone;

  final LocalShowStore _rows;

  /// When the whole folder was last scanned: a new show has no date yet.
  DateTime? _scannedAt;

  final LocalScanner _scanner;
  List<PodcastFeed>? _shows;

  LocalAccess get access {
    return _access;
  }

  /// Every audio file of the folder.
  List<PhoneFile> get files {
    return [
      for (final PodcastFeed(:podcast, :episodes) in _shows ?? const [])
        for (final episode in episodes) _phoneFile(PodcastEpisode(podcast, episode)),
    ];
  }

  /// The folder that the user picked, if any; `null` until [init] has run.
  RootFolder? get folder {
    return _folder;
  }

  bool get folderMissing {
    return _folderMissing;
  }

  bool get isScanning {
    return _scanning;
  }

  /// The folder of each feed that a folder names: the first by path.
  Map<FeedUrl, FolderUrl> get linkedFolders {
    return _linked ??= () {
      final linked = <FeedUrl, FolderUrl>{};
      final links = _links.entries.toList()..sort((a, b) => '${a.key}'.compareTo('${b.key}'));
      for (final MapEntry(key: folder, value: feedUrl) in links) {
        linked.putIfAbsent(feedUrl, () => folder);
      }
      return linked;
    }();
  }

  /// The stored shows, `null` before the first scan of the folder.
  List<PodcastFeed>? get shows {
    return _shows;
  }

  /// Keeps that the folder of [show] names [feed]: a download just wrote its
  /// `.podkast.json`.
  Future<void> addLink(
    ShowFolder show,
    FeedUrl feed,
  ) async {
    final url = FolderUrl.ofShow(show);
    if (_links[url] == feed) return;
    await _db
        .into(_db.folderLinks)
        .insertOnConflictUpdate(
          FolderLinksCompanion.insert(
            feedUrl: '$feed',
            folderUrl: '$url',
          ),
        );
    _linksDuringScan?[url] = feed;
    _setLinks({..._links, url: feed});
    notifyListeners();
  }

  /// Whether a save can write in the folder: asked now, because the last scan
  /// can be old.
  Future<bool> canUseFolder() async {
    final folder = _folder;
    if (folder == null) return false;
    return switch (await _folderAccess.hasAccess(folder)) {
      Err() || Ok(value: false) => false,
      Ok(value: true) => switch (await _folderAccess.files(
        folder,
        folder.looseFiles,
        recursive: false,
      )) {
        Err() => false,
        Ok() => true,
      },
    };
  }

  /// Scans [folder], that the user just picked. The same folder again only
  /// gives its access back: nothing is forgotten.
  Future<void> changeFolder(RootFolder folder) async {
    if (folder != _folder) await _moveTo(folder);
    await rescanAfterChange();
  }

  /// Deletes the audio files at [paths] in the folder, then scans their
  /// shows once. A file that does not delete (gone already) stays out.
  Future<Result<void, FolderFailure>> deleteFiles(Iterable<FilePath> paths) async {
    final folder = _folder;
    if (folder == null) {
      return Err(
        FolderMissing(
          paths.firstOrNull?.value ?? '',
        ),
      );
    }
    final shows = <ShowFolder>{};
    for (final path in paths) {
      if (await _folderAccess.delete(folder, path) case Err(:final failure)) {
        debugPrint('Not deleted: ${path.value}: $failure');
      }
      if (folder.showOf(path) case final show?) shows.add(show);
    }
    return scanChanged(shows);
  }

  /// The feed of [folder] when it is the folder linked to this feed.
  FeedUrl? feedOf(FolderUrl folder) {
    return switch (_links[folder]) {
      final feed? when linkedFolders[feed] == folder => feed,
      _ => null,
    };
  }

  /// The file of [item] in the folder linked to its feed, if any: the one that
  /// has the name the app gives to this episode.
  Episode? fileOf(PodcastEpisode item) {
    final folder = linkedFolders[item.podcast.feedUrl];
    if (folder == null) return null;
    return _namesOf(folder)[episodeFileName(item.episode).key];
  }

  /// Takes the folder of the access that Android keeps, when the app has none:
  /// the answer of a pick can go with the engine that asked for it.
  Future<void> findPicked() async {
    if (_folder != null || _stopping.running != null) return;
    final stops = _stops;
    switch (await _folderAccess.grantedFolder()) {
      case Err(:final failure):
        debugPrint('No picked folder: $failure');
      case Ok(value: final folder):
        // A stop gives this access back: its folder must not come back.
        if (folder == null || _folder != null || stops != _stops) return;
        await changeFolder(folder);
    }
  }

  /// The folder that a download of [feed] uses: see [linkedFolders].
  FolderUrl? folderOf(FeedUrl feed) {
    return linkedFolders[feed];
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
  Future<void> loadFolder() async {
    _folder ??= await _folderPreference.load();
  }

  @override
  DateTime now() {
    return _clock();
  }

  /// The files of the folder linked to [feed] that are no episode of
  /// [episodes]: renamed, or gone from the feed.
  List<Episode> otherFiles(
    FeedUrl feed,
    List<Episode> episodes,
  ) {
    final folder = linkedFolders[feed];
    if (folder == null) return const [];
    final known = {
      for (final episode in episodes) episodeFileName(episode).key,
    };
    return [
      for (final MapEntry(key: name, value: file) in _namesOf(folder).entries)
        if (!known.contains(name)) file,
    ];
  }

  /// The address that a player opens for the [audio] of an episode.
  AudioUrl playableUrl(AudioUrl audio) {
    final folder = _folder;
    final file = audio.file;
    if (folder == null || file == null || folder.showOf(file) == null) {
      return audio;
    }
    return _folderAccess.audioUrlOf(folder, file);
  }

  /// Rescans the show's folder: only its new or changed files, or all with
  /// [force].
  @override
  Future<Result<void, RefreshFailure>> readSource(
    Podcast podcast, {
    required bool force,
  }) async {
    final folder = podcast.feedUrl.folder;
    if (folder == null) {
      throw ArgumentError.value(
        podcast,
        'podcast',
        'Not a local podcast',
      );
    }
    final scan = await scanShow(folder, force: force);
    return scan.mapFailure(FolderNotRead.new);
  }

  /// Rescans the whole folder, or joins the rescan that runs.
  Future<void> rescan() async {
    if (_folder == null) return;
    await _rescanning.run(_rescan);
  }

  /// Rescans the whole folder after the scan that runs: it can have missed the
  /// last change.
  Future<void> rescanAfterChange() async {
    await _settled([?_rescanning.running]);
    await rescan();
  }

  /// Rescans the whole folder when its last scan is stale.
  Future<void> rescanIfStale() async {
    if (isStale(_scannedAt, openMaxAge, now: now())) await rescan();
  }

  /// For a return to the app: the user can have picked a folder or changed
  /// its files.
  Future<void> rescanOnReturn() async {
    await findPicked();
    await rescanIfStale();
  }

  /// Scans the [folders] of shows that the app just changed, after the scans
  /// that run: they listed the folder before the change.
  Future<Result<void, FolderFailure>> scanChanged(Iterable<ShowFolder> folders) async {
    for (final folder in folders) {
      final show = FolderUrl.ofShow(folder);
      await _settled([?_rescanning.running, ?_inFlight[show]]);
      if (await scanShow(show) case Err(:final failure)) return Err(failure);
    }
    return const Ok(null);
  }

  /// Scans the show in this folder and stores it. With [force], reads all its
  /// files, after the scans in flight: they can store what they knew.
  Future<Result<void, FolderFailure>> scanShow(
    FolderUrl show, {
    bool force = false,
  }) {
    final running = _inFlight[show];
    if (running != null && !force) return running;
    final scan = _scanShow(
      show,
      after: [?running, if (force) ?_rescanning.running],
      force: force,
    );
    _inFlight[show] = scan;
    return scan.whenComplete(() {
      if (!identical(_inFlight[show], scan)) return;
      // This is the future that the callers have: they read it.
      // ignore: hardening/no_ignored_result
      _inFlight.remove(show);
    });
  }

  /// Gives the access to the folder back to Android, and takes its podcasts out
  /// of the app. The files and the progress stay.
  Future<void> stopUsingFolder() {
    return _stopping.run(_stop);
  }

  Future<bool> _checkAccess(RootFolder folder) async {
    final hasAccess = switch (await _folderAccess.hasAccess(folder)) {
      Err(:final failure) => _noAccess(failure),
      Ok(:final value) => value,
    };
    if (folder == _folder) {
      _access = hasAccess ? LocalAccess.granted : LocalAccess.lost;
    }
    return hasAccess;
  }

  /// Forgets the progress of files the scan of [folder] did not find, and that
  /// the app [downloaded] them. Tells [_onFilesGone] those it had stored.
  Future<void> _forgetGone(
    RootFolder folder, {
    required Set<FilePath> downloaded,
    required List<ScannedShow> found,
    required bool Function(EpisodeKey key) inFeed,
    required KnownFiles known,
  }) async {
    final present = {
      for (final show in found)
        for (final file in show.files) file.episode.guid,
    };
    await _history?.forgetWhere((key) => inFeed(key) && !present.contains(key.id));
    final gone = {
      for (final file in known.files)
        if (!present.contains(file.episode.guid)) file.episode.audioUrl,
    };
    await _rows.forgetDownloaded([
      for (final path in downloaded)
        if (folder.showOf(path) case final show?)
          if (EpisodeKey(
                FolderUrl.ofShow(show).feed,
                EpisodeId(path.value),
              )
              case final key when inFeed(key) && !present.contains(key.id))
            path,
    ]);
    if (gone.isNotEmpty) await _onFilesGone?.call(gone);
  }

  /// Forgets the rows of the folder before: the app has no access to it any
  /// more. Only the episode in the player stays.
  Future<void> _moveTo(RootFolder? folder) async {
    final before = _folder;
    // First: a scan that runs then stores nothing more for the old folder.
    _folder = folder;
    _access = folder == null ? LocalAccess.unknown : LocalAccess.granted;
    _folderMissing = false;
    _scannedAt = null;
    _shows = null;
    _filesByName = null;
    if (before != null) {
      final url = FolderUrl.ofRoot(before);
      bool inFolder(FeedUrl feed) {
        return url.holds(feed.value);
      }

      final known = await _rows.knownFiles(inFolder);
      await _onFilesGone?.call({
        for (final file in known.files) file.episode.audioUrl,
      });
      await _db.transaction(() async {
        await _rows.delete(inFolder, keepInUse: true);
        await _rows.deleteLinks(url);
      });
    }
    _setLinks(const {});
    notifyListeners();
    await _folderPreference.save(folder);
  }

  /// The files of the show at [folder], by lower-case name.
  Map<FileKey, Episode> _namesOf(FolderUrl folder) {
    final index = _filesByName ??= {
      for (final PodcastFeed(:podcast, :episodes) in _shows ?? const [])
        ?podcast.feedUrl.folder: {
          for (final episode in episodes) ?episode.audioUrl.file?.name.key: episode,
        },
    };
    return index[folder] ?? const {};
  }

  /// Not known is as no access: the next scan asks again.
  bool _noAccess(FolderFailure failure) {
    debugPrint('Access to the folder: $failure');
    return false;
  }

  /// [shows] are fresh. Their images are files: checking them costs nothing.
  Future<void> _noteRead(List<ScannedShow> shows) async {
    final urls = [for (final show in shows) show.podcast.feedUrl];
    await stored.markScanned(urls, now());
    await checkArtworks(urls, force: true);
  }

  PhoneFile _phoneFile(PodcastEpisode item) {
    final known = switch (item.episode.audioUrl.file) {
      final path? => _known[path],
      null => null,
    };
    return PhoneFile(
      item: item,
      modified: known?.modified ?? DateTime.fromMillisecondsSinceEpoch(0),
      sizeInBytes: known?.sizeInBytes ?? item.episode.sizeInBytes ?? ByteSize.zero,
    );
  }

  Future<void> _rescan() async {
    _scanning = true;
    notifyListeners();
    try {
      // They can store a newer state than the one this scan would know.
      await _settled([..._inFlight.values]);
      RootFolder? scanned;
      // Again when the user picks another folder during the scan.
      while (true) {
        final folder = _folder;
        if (folder == null || folder == scanned) break;
        scanned = folder;
        await _scanFolder(folder);
      }
    } finally {
      _scanning = false;
      notifyListeners();
    }
  }

  Future<void> _scanFolder(RootFolder folder) async {
    final url = FolderUrl.ofRoot(folder);
    try {
      final known = await _rows.knownFiles((feed) => url.holds(feed.value));
      final downloaded = await _rows.downloadedFiles();
      var links = const <FolderUrl, FeedUrl>{};
      _linksDuringScan = {};
      final scan = await _checkAccess(folder)
          ? await _scanner.scanAll(
              folder,
              known: known,
              onLinks: (found) async => links = found,
              onPart: (show) => _storePart(folder, show),
            )
          : Err<List<ScannedShow>, FolderFailure>(FolderMissing(folder.value));
      if (folder != _folder) return;
      switch (scan) {
        case Err(failure: FolderMissing()):
          // The folder was renamed, or the access taken back, not a deletion:
          // keep the rows and the history.
          _shows = const [];
          _filesByName = null;
          _scannedAt = null;
          _folderMissing = _access == LocalAccess.granted;
        case Err(:final failure):
          debugPrint('Scan of the folder: $failure');
        case Ok(value: final shows):
          await _storeAll(
            folder,
            shows,
            downloaded: downloaded,
            known: known,
            links: links,
          );
      }
    } finally {
      _linksDuringScan = null;
    }
  }

  Future<Result<void, FolderFailure>> _scanShow(
    FolderUrl url, {
    required List<Future<void>> after,
    required bool force,
  }) async {
    await _settled(after);
    final folder = _folder;
    if (folder == null) return Err(FolderMissing(url.show.value));
    final known = await _rows.knownFiles((feed) => feed == url.feed);
    // Before the scan: it does not see a download that ends during it.
    final downloaded = await _rows.downloadedFiles();
    final ScannedShow show;
    switch (await _scanner.scanShow(
      folder,
      url.show,
      known: force ? known.outdated : known,
    )) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        show = value;
    }
    if (folder != _folder) return const Ok(null);
    final changed = await _db.transaction(() => _rows.store(show));
    await _noteRead([show]);
    if (!changed) return const Ok(null);
    await _forgetGone(
      folder,
      downloaded: downloaded,
      found: [show],
      inFeed: (key) => key.idIn(url.feed) != null,
      known: known,
    );
    await _showStored(folder);
    notifyListeners();
    return const Ok(null);
  }

  void _setLinks(Map<FolderUrl, FeedUrl> links) {
    _links = links;
    _linked = null;
  }

  /// Waits for the end of [scans]. Their callers have the failures.
  Future<void> _settled(List<Future<void>> scans) async {
    for (final scan in scans) {
      await scan;
    }
  }

  /// Nothing when the user left [folder] during the read.
  Future<void> _showStored(RootFolder folder) async {
    final url = FolderUrl.ofRoot(folder);
    final shows = await _rows.storedShows(url);
    final links = await _rows.links(url);
    final known = await _rows.knownFiles((feed) => url.holds(feed.value));
    if (folder != _folder) return;
    _shows = shows;
    _setLinks(links);
    _known = known;
    _filesByName = null;
  }

  Future<void> _stop() async {
    _stops++;
    await _moveTo(null);
    if (await _folderAccess.release() case Err(:final failure)) {
      debugPrint('The access to the folder stays: $failure');
    }
  }

  /// Keeps the [shows] and the [links] that a scan of the whole [folder] found,
  /// in place of what the app [known] before.
  Future<void> _storeAll(
    RootFolder folder,
    List<ScannedShow> shows, {
    required Set<FilePath> downloaded,
    required KnownFiles known,
    required Map<FolderUrl, FeedUrl> links,
  }) async {
    final url = FolderUrl.ofRoot(folder);
    await _db.transaction(() async {
      for (final show in shows) {
        await _rows.store(show);
      }
      await _rows.deleteLinks(url);
      await _rows.storeLinks({...links, ...?_linksDuringScan});
      final found = {for (final s in shows) s.podcast.feedUrl};
      await _rows.delete((feed) => url.holds(feed.value) && !found.contains(feed));
    });
    await _forgetGone(
      folder,
      downloaded: downloaded,
      found: shows,
      inFeed: (key) => key.isIn(url),
      known: known,
    );
    await _noteRead(shows);
    if (folder != _folder) return;
    _scannedAt = now();
    _folderMissing = false;
    await _showStored(folder);
  }

  /// Keeps what a long scan read so far: the next one reads only the rest, and
  /// the list shows it.
  Future<void> _storePart(
    RootFolder folder,
    ScannedShow show,
  ) async {
    if (folder != _folder) return;
    await _db.transaction(() => _rows.store(show));
    await _showStored(folder);
    notifyListeners();
  }
}
