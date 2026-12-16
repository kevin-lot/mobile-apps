import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_ui/app_flavor.dart';
import 'package:shared_ui/app_theme.dart';

import 'src/cast/cast_sync.dart';
import 'src/cast/google_caster.dart';
import 'src/data/cached_directory.dart';
import 'src/data/chapters_file.dart';
import 'src/data/itunes_search_client.dart';
import 'src/data/merged_directory.dart';
import 'src/data/podcast_index_client.dart';
import 'src/data/rss_feed.dart';
import 'src/data/typeahead_directory.dart';
import 'src/db/database.dart';
import 'src/library/artworks.dart';
import 'src/library/backup.dart';
import 'src/library/cover_seeds.dart';
import 'src/library/download_keep_alive.dart';
import 'src/library/downloads.dart';
import 'src/library/feed_refresher.dart';
import 'src/library/feed_repository.dart';
import 'src/library/library_order.dart';
import 'src/library/podcast_archive.dart';
import 'src/library/podcast_index_key.dart';
import 'src/library/settings.dart';
import 'src/library/subscriptions.dart';
import 'src/library/trending_store.dart';
import 'src/local/folder_access.dart';
import 'src/local/id3_chapters.dart';
import 'src/local/local_library.dart';
import 'src/local/local_scanner.dart';
import 'src/models/podcast_episode.dart';
import 'src/playback/audio_handler.dart';
import 'src/playback/listening_history.dart';
import 'src/playback/next_preloader.dart';
import 'src/playback/playback.dart';
import 'src/playback/player_chapters.dart';
import 'src/playback/podcast_sound.dart';
import 'src/playback/queue_store.dart';
import 'src/providers/provider_scope.dart';
import 'src/providers/services.dart';
import 'src/ratings/apple_ratings.dart';
import 'src/ui/root_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final support = await getApplicationSupportDirectory();
  final settings = SharedPreferencesSettings();
  // The restore chosen in the settings, before anything reads the data.
  final restored = await applyPendingRestore(support.path, settings);
  final db = AppDatabase.open();

  final history = ListeningHistory(DatabaseProgressStore(db));
  final subscriptions = SubscriptionStore(db);
  final libraryOrder = LibraryOrderStore(db);
  final downloads = DownloadManager(
    db: db,
    directory: '${support.path}/downloads',
    keepAlive: const AndroidDownloadKeepAlive(),
  );
  // The user's own Podcast Index key, entered in the settings.
  final podcastIndexKey = PodcastIndexKeyStore(const DeviceSecretStorage());
  final seeds = CoverSeeds.load(db);
  // Future.wait, not a record's wait: the error comes as it is, not in
  // a ParallelWaitError.
  await Future.wait([
    downloads.load(),
    history.load(),
    libraryOrder.load(),
    podcastIndexKey.load(),
    seeds,
    subscriptions.load(),
  ]);
  final coverSeeds = await seeds;
  final artworks = Artworks(seeds: coverSeeds);
  // The backup has no audio files: the newer ones have no row any more.
  if (restored) await downloads.deleteUnlisted();

  final sounds = PodcastSoundStore(settings);
  await sounds.load();
  final cache = await getApplicationCacheDirectory();
  // The archive saves covers here, and the scan reads them.
  final covers = '${support.path}/covers';
  const folder = AndroidFolderAccess();
  late final PodkastAudioHandler playback;
  final library = LocalLibrary(
    artworks: artworks,
    db: db,
    folderAccess: folder,
    folderPreference: SharedPreferencesFolderPreference(),
    history: history,
    onFilesGone: (audioUrls) => _unqueue(playback, audioUrls),
    scanner: LocalScanner(
      artworkCachePath: '${cache.path}/artwork',
      folder: folder,
      savedCoversPath: covers,
    ),
  );
  // Before the playback: a headset can start it at once.
  await library.loadFolder();
  // Downloaded episodes play from their file, so they work offline.
  Uri audioUriFor(PodcastEpisode item) =>
      downloads.localFileFor(item) ??
      library.playableUrl(item.episode.audioUrl);
  playback = await initPlayback(
    artworkFile: artworks.fileOf,
    audioUriFor: audioUriFor,
    history: history,
    // The next queued episode, fetched before its turn.
    preloader: NextPreloader(directory: '${cache.path}/next'),
    queueStore: DatabaseQueueStore(db),
    sounds: sounds,
  );

  // Shows the stored shows, then scans in the background, and again on
  // every return to the app.
  unawaited(library.init());
  library.rescanOnResume();

  // Google Cast: Android only (no Cast button elsewhere).
  final caster = GoogleCaster.create();
  if (caster is GoogleCaster) unawaited(caster.init());
  // Progress saved, and the queue carrying on, while a speaker plays.
  CastSync(caster: caster, playback: playback).start();
  final chapters = PlayerChapters(
    audioUriFor: audioUriFor,
    db: db,
    fetcher: ChaptersFileClient(),
    readFile: (audio) => deviceChapters(audio, folder: folder),
  )..follow(playback.nowPlaying, caster: caster);

  final feeds = FeedRepository(
    artworks: artworks,
    db: db,
    fetcher: RssFeedClient(),
  );
  // Subscriptions older than 6 hours: now, and on every return to the app.
  FeedRefresher(feeds: feeds, subscriptions: subscriptions).start();
  final podcastIndex = PodcastIndexClient(
    credentials: () => podcastIndexKey.credentials,
  );
  // Apple ranks by popularity, Podcast Index knows more shows: both.
  final cachedDirectory = CachedPodcastDirectory(
    MergedDirectory(apple: ItunesSearchClient(), index: podcastIndex),
  );
  final directory = TypeaheadDirectory(cachedDirectory);
  runApp(
    ProviderScope(
      overrides: [
        playbackProvider.overrideWithValue(playback),
        artworksProvider.overrideWithValue(artworks),
        coverSeedsProvider.overrideWithValue(coverSeeds),
        podcastIndexKeyProvider.overrideWithValue(podcastIndexKey),
        subscriptionsProvider.overrideWithValue(subscriptions),
        downloadsProvider.overrideWithValue(downloads),
        backupsProvider.overrideWithValue(
          Backups(db: db, settings: settings, supportFolder: support.path),
        ),
        archiveProvider.overrideWithValue(
          PodcastArchive(
            coversDirectory: covers,
            downloads: downloads,
            folder: folder,
            tempDirectory: '${cache.path}/archive',
          ),
        ),
        feedsProvider.overrideWithValue(feeds),
        libraryOrderProvider.overrideWithValue(libraryOrder),
        localLibraryProvider.overrideWithValue(library),
        playerChaptersProvider.overrideWithValue(chapters),
        directoryProvider.overrideWithValue(directory),
        casterProvider.overrideWithValue(caster),
        ratingsProvider.overrideWithValue(
          AppleRatings(
            db: db,
            lookup: podcastIndex,
            source: ApplePodcastsPage(),
          ),
        ),
        trendingProvider.overrideWithValue(
          TrendingStore(db: db, directory: directory),
        ),
      ],
      retry: noRetry,
      child: const PodkastApp(),
    ),
  );
}

ThemeData _theme(Brightness brightness) =>
    appTheme(brightness: brightness, seed: Colors.deepPurple);

/// Takes the files deleted from the podcasts folder out of the queue.
Future<void> _unqueue(Playback playback, Set<Uri> audioUrls) async {
  final queued = playback.upNext.value;
  for (var i = queued.length - 1; i >= 0; i--) {
    if (audioUrls.contains(queued[i].episode.audioUrl)) {
      await playback.removeFromQueue(i);
    }
  }
}

/// The app's root: themes and the first screen. Its services come from the
/// enclosing [ProviderScope] (see `providers/services.dart`).
class PodkastApp extends StatelessWidget {
  const PodkastApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    darkTheme: _theme(.dark),
    home: const RootScreen(),
    theme: _theme(.light),
    title: appTitle('Podkast'),
  );
}
