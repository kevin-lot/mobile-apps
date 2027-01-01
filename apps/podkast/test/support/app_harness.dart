/// The whole app, pumped with fakes for the outside world, and the steps
/// most app tests start with.
library;

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/main.dart';
import 'package:podkast/src/cast/cast_sync.dart';
import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/data/podcast_index_client.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/backup.dart';
import 'package:podkast/src/library/downloads.dart';
import 'package:podkast/src/library/feed_repository.dart';
import 'package:podkast/src/library/library_order.dart';
import 'package:podkast/src/library/opened_link.dart';
import 'package:podkast/src/library/podcast_index_key.dart';
import 'package:podkast/src/library/storage_space.dart';
import 'package:podkast/src/library/subscriptions.dart';
import 'package:podkast/src/library/trending_store.dart';
import 'package:podkast/src/local/id3_chapters.dart';
import 'package:podkast/src/local/local_library.dart';
import 'package:podkast/src/local/local_scanner.dart';
import 'package:podkast/src/local/podcast_folders.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/playback/episode_player.dart';
import 'package:podkast/src/playback/listening_history.dart';
import 'package:podkast/src/playback/player_chapters.dart';
import 'package:podkast/src/playback/sleep_timer.dart';
import 'package:podkast/src/providers/services.dart';
import 'package:podkast/src/ratings/apple_ratings.dart';
import 'package:podkast/src/ui/texts.dart';
import 'package:shared_app/providers.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_storage/settings.dart';
import 'package:shared_testing/language_choice.dart';
import 'package:shared_ui/app_theme.dart';

import 'fake_artworks.dart';
import 'fake_folder.dart';
import 'fakes.dart';

/// The app under test: its player (a fake) and the stores tests inspect.
class TestApp {
  const TestApp({
    required this.db,
    required this.downloads,
    required this.library,
    required this.libraryOrder,
    required this.playback,
    required this.root,
    required this.settings,
    required this.sleepTimer,
    required this.subscriptions,
    required this.supportFolder,
  });

  final AppDatabase db;
  final DownloadManager downloads;
  final LocalLibrary library;
  final LibraryOrderStore libraryOrder;
  final FakePlayback playback;

  /// The podcasts folder of `realFolder`.
  final String root;

  final MemorySettings settings;
  final SleepTimer sleepTimer;
  final SubscriptionStore subscriptions;

  /// Where a restore waits for the next start.
  final String supportFolder;
}

/// Searches "dart" in Find podcasts, and opens Dart Weekly: not subscribed, its episodes do not play.
Future<void> findDartWeekly(WidgetTester tester) async {
  if (find.byType(SearchBar).evaluate().isEmpty) {
    await openFindPodcasts(tester);
  }
  await tester.enterText(find.byType(SearchBar), 'dart');
  await waitForSearch(tester);
  await tester.tap(find.text('Dart Weekly').first);
  await tester.pumpAndSettle();
}

/// Subscribes to Dart Weekly, and opens it from the podcast list, where its episodes play.
/// The subscription goes straight to the store: a search in each test is slow, and browse_test has it.
Future<void> openDartWeekly(WidgetTester tester) async {
  final container = ProviderScope.containerOf(tester.element(find.byType(PodkastApp)));
  await container.read(subscriptionsProvider).subscribe(dartPodcast);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Dart Weekly').first);
  await tester.pumpAndSettle();
}

/// The podcast list → Find podcasts (trending and search).
Future<void> openFindPodcasts(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Find podcasts'));
  await tester.pumpAndSettle();
}

/// Pumps the app with its services as in `main`, fakes for the network,
/// the player, the folder and the disk; each can be replaced.
/// To test one screen, give it as [app], in [screenAlone]: no list of podcasts, no way to the screen.
/// A screen that opens on an endless animation never [settles].
Future<TestApp> pumpApp(
  WidgetTester tester, {
  Widget app = const PodkastApp(),
  Backups Function(AppDatabase db)? backups,
  Caster? caster,
  FakeChaptersFetcher? chaptersFetcher,
  FakeDirectory? directory,
  http.Client? downloadClient,
  AppExit? exitApp,
  ExportFolder? exportFolder,
  FakeFeedFetcher? feedFetcher,
  FeedLookup? feedLookup,
  FakeFolderAccess? folderAccess,
  ListeningHistory? history,
  LocalLibrary Function(AppDatabase db)? library,
  OpenedLink? openedLink,
  FilePicker? pickFile,
  FolderPicker? pickFolder,
  TextFilePicker? pickTextFile,
  PodcastIndexKeyStore? podcastIndexKey,
  AppleRatingSource? ratingSource,
  bool realFolder = false,
  Future<void> Function(ListeningHistory history)? seedProgress,
  bool settles = true,
  StorageSpace? storage,
  List<Podcast> subscribed = const [],
}) async {
  // The settings read it.
  FakeLanguageChoice();
  final db = memoryDatabase();
  // The app goes first: it watches the database. flutter_test leaves it
  // mounted after a failure, and it then keeps the test process alive.
  addTearDown(() async {
    try {
      await tester.pumpWidget(const SizedBox.shrink());
    } finally {
      await db.close();
    }
  });
  // As in the app: progress in the database (the listening summary reads
  // it there). [seedProgress] sets some before the app starts.
  final progress = history ?? ListeningHistory(DatabaseProgressStore(db));
  await seedProgress?.call(progress);
  final playback = FakePlayback(history: progress);
  final access = folderAccess ?? FakeFolderAccess();
  final downloadDir = Directory.systemTemp.createTempSync('podkast_app_');
  addTearDown(() => downloadDir.deleteSync(recursive: true));
  // With [realFolder]: an empty podcasts folder on the disk, and its scan.
  final root = Directory('${downloadDir.path}/Podcasts');
  if (realFolder) root.createSync();
  LocalLibrary realLibrary(AppDatabase db) {
    return fakeLibrary(
      db: db,
      folder: MemoryFolderPreference(RootFolder(root.path)),
      folderAccess: access,
      scanner: LocalScanner(
        artworkCache: Directory('${downloadDir.path}/art'),
        folder: access,
      ),
    );
  }

  final localLibrary = (library ?? (realFolder ? realLibrary : (db) => fakeLibrary(db: db, folderAccess: access)))(db);
  // A real scan needs real time.
  await tester.runAsync(localLibrary.init);
  final subscriptions = SubscriptionStore(db);
  for (final podcast in subscribed) {
    await subscriptions.subscribe(podcast);
  }
  final libraryOrder = LibraryOrderStore(db);
  await libraryOrder.load();
  addTearDown(libraryOrder.dispose);
  // No real network in tests: every download fails unless overridden.
  http.Client client() {
    return downloadClient ?? MockClient((_) async => http.Response('', 404));
  }

  final downloads = DownloadManager(
    db: db,
    folders: PodcastFolders(
      coversDirectory: Directory('${downloadDir.path}/covers'),
      folder: access,
      httpClient: client(),
      library: localLibrary,
      tempDirectory: Directory('${downloadDir.path}/temp'),
    ),
    httpClient: client(),
    library: localLibrary,
    tempDirectory: Directory('${downloadDir.path}/temp'),
  );
  await downloads.load();
  final speaker = caster ?? NoCaster();
  final sleepTimer = SleepTimer();
  sleepTimer.follow(
    EpisodePlayer(
      caster: speaker,
      playback: playback,
      sleepTimer: sleepTimer,
    ),
  );
  addTearDown(sleepTimer.dispose);
  final castSync = CastSync(
    caster: speaker,
    playback: playback,
    sleepTimer: sleepTimer,
  )..start();
  addTearDown(castSync.dispose);
  final chapters = PlayerChapters(
    audioUriFor: (item) => localLibrary.playableUrl(downloads.localFileFor(item) ?? item.episode.audioUrl),
    db: db,
    fetcher: chaptersFetcher ?? FakeChaptersFetcher(),
    readFile: (audio) => deviceChapters(audio, folder: access),
  )..follow(playback.nowPlaying, caster: speaker);
  final podcastDirectory = directory ?? FakeDirectory();
  final settings = MemorySettings();
  final supportFolder = '${downloadDir.path}/support';
  Directory(supportFolder).createSync();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        artworksProvider.overrideWithValue(FakeArtworks()),
        folderAccessProvider.overrideWithValue(access),
        playbackProvider.overrideWithValue(playback),
        sleepTimerProvider.overrideWithValue(sleepTimer),
        podcastIndexKeyProvider.overrideWithValue(podcastIndexKey ?? PodcastIndexKeyStore(MemorySecretStorage())),
        subscriptionsProvider.overrideWithValue(subscriptions),
        downloadsProvider.overrideWithValue(downloads),
        feedLookupProvider.overrideWithValue(feedLookup ?? FakeFeedLookup()),
        openedLinkProvider.overrideWithValue(openedLink ?? FakeOpenedLink()),
        feedsProvider.overrideWithValue(
          FeedRepository(
            db: db,
            fetcher: feedFetcher ?? FakeFeedFetcher(),
          ),
        ),
        libraryOrderProvider.overrideWithValue(libraryOrder),
        localLibraryProvider.overrideWithValue(localLibrary),
        playerChaptersProvider.overrideWithValue(chapters),
        directoryProvider.overrideWithValue(podcastDirectory),
        casterProvider.overrideWithValue(speaker),
        ratingsProvider.overrideWithValue(
          AppleRatings(
            db: db,
            lookup: FakeItunesIdLookup(ItunesId(77)),
            source: ratingSource ?? FakeRatingSource(),
          ),
        ),
        trendingProvider.overrideWithValue(
          TrendingStore(
            db: db,
            directory: podcastDirectory,
          ),
        ),
        storageSpaceProvider.overrideWithValue(storage ?? FakeStorageSpace()),
        settingsProvider.overrideWithValue(settings),
        backupsProvider.overrideWithValue(
          backups?.call(db) ??
              Backups(
                db: db,
                settings: settings,
                supportFolder: Directory(supportFolder),
              ),
        ),
        appExitProvider.overrideWithValue(exitApp ?? () async {}),
        if (pickFile != null) filePickerProvider.overrideWithValue(pickFile),
        if (pickFolder != null) folderPickerProvider.overrideWithValue(pickFolder),
        if (exportFolder != null) exportFolderProvider.overrideWithValue(exportFolder),
        if (pickTextFile != null) textFilePickerProvider.overrideWithValue(pickTextFile),
      ],
      retry: noRetry,
      child: app,
    ),
  );
  await (settles ? tester.pumpAndSettle() : settle(tester));
  return TestApp(
    db: db,
    downloads: downloads,
    library: localLibrary,
    libraryOrder: libraryOrder,
    playback: playback,
    root: root.path,
    settings: settings,
    sleepTimer: sleepTimer,
    subscriptions: subscriptions,
    supportFolder: supportFolder,
  );
}

/// An app with only [screen], for a test of this screen, in the theme of Podkast.
Widget screenAlone(Widget screen) {
  return MaterialApp(
    home: screen,
    localizationsDelegates: podkastTextsDelegates,
    theme: appTheme(
      brightness: Brightness.light,
      seed: Colors.deepPurple,
    ),
  );
}

/// Like `pumpAndSettle`, for screens with a looping animation: it never
/// settles, so pump long enough for the transitions to end.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// A phone in portrait, with the letters [scale] times larger.
void usePhoneWithFont(
  WidgetTester tester, {
  required double scale,
}) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// Lets the search debounce (700 ms) fire and the results render.
Future<void> waitForSearch(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 800));
  await tester.pumpAndSettle();
}
