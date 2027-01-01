/// The podcast list: subscriptions and the folder on the device.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/drift.dart' show Value;
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/library_order.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/app_logo.dart';
import 'package:podkast/src/ui/motion.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:shared_result/result.dart';
import 'package:shared_storage/settings.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/setup_card.dart';
import 'package:shared_ui/spinning_refresh.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fake_folder.dart';
import '../support/fakes.dart';

/// The titles of the podcasts, in their order.
List<String> gridTitles(WidgetTester tester) {
  return [
    for (final tile in tester.widgetList<Tooltip>(
      find.descendant(
        matching: find.byType(Tooltip),
        of: find.byType(GridView),
      ),
    ))
      if (tile.message case final message?) message.split(' · ').first,
  ];
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  for (final scale in const [1.5, 2.0]) {
    testWidgets(
      'font at $scale×: the empty library fits a phone',
      (tester) async {
        usePhoneWithFont(tester, scale: scale);
        await pumpApp(tester);
        expect(find.textContaining('No podcasts yet.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'a phone in French: the texts are in French',
    (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await pumpApp(tester);
      expect(
        find.textContaining('Pas encore de podcast.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Paramètres'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Langue du téléphone'), 200);
      expect(find.text('Langue'), findsOneWidget);
    },
  );

  testWidgets(
    'one list: subscriptions and the folder, in order',
    (
      tester,
    ) async {
      await pumpApp(
        tester,
        library: (db) => fakeLibrary(
          db: db,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      expect(gridTitles(tester), ['Archive Talk']);
      await openDartWeekly(tester); // Subscribes.
      // Back home (podcast page, then Find podcasts).
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      // In the order they came, wherever the episodes come from: the new
      // subscription at the end.
      expect(
        gridTitles(tester),
        ['Archive Talk', 'Dart Weekly'],
      );
    },
  );

  testWidgets(
    'a move stays: the next start reads it',
    (tester) async {
      final handle = tester.ensureSemantics();
      final app = await pumpApp(
        tester,
        library: (db) => fakeLibrary(
          db: db,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      await openDartWeekly(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      // Every tile came in: a tile that waits for its turn has no semantics.
      await tester.pump(EntranceStagger.window);
      await tester.pumpAndSettle();
      expect(
        gridTitles(tester),
        ['Archive Talk', 'Dart Weekly'],
      );

      // As TalkBack does it; a drag gives the same move.
      final node = find.semantics
          .byPredicate((node) => node.getSemanticsData().tooltip.startsWith('Dart Weekly'))
          .evaluate()
          .single;
      tester.binding.performSemanticsAction(
        SemanticsActionEvent(
          arguments: node.getSemanticsData().customSemanticsActionIds?.first,
          nodeId: node.id,
          type: SemanticsAction.customAction,
          viewId: tester.view.viewId,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        gridTitles(tester),
        ['Dart Weekly', 'Archive Talk'],
      );
      final next = LibraryOrderStore(app.db);
      await next.load();
      addTearDown(next.dispose);
      expect(next.positions[dartPodcast.feedUrl], 0);
      handle.dispose();
    },
  );

  testWidgets(
    'the settings give the lines of each category, kept for the next '
    'start',
    (tester) async {
      final app = await pumpApp(tester);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('1 line'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Lines for each category')).dy,
        greaterThan(tester.getTopLeft(find.text('On this phone')).dy),
      );
      await tester.ensureVisible(find.text('Lines for each category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lines for each category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2 lines'));
      await tester.pumpAndSettle();
      expect(find.text('2 lines'), findsOneWidget);
      expect(
        app.settings.values,
        {
          const SettingKey('library.categoryLines'): 'two',
        },
      );
    },
  );

  testWidgets(
    'a folder\'s shows are listed and play their files',
    (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        library: (db) => fakeLibrary(
          db: db,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      final playback = app.playback;

      expect(find.text('Archive Talk'), findsWidgets);

      await tester.tap(find.text('Archive Talk').first);
      await tester.pumpAndSettle();
      expect(find.text('55 min'), findsOneWidget);

      await tester.episode('Old episode 2').tap();
      expect(
        playback.calls,
        [
          'playEpisode /music/Podcasts/Archive Talk/ep2.mp3',
        ],
      );
      expect(
        playback.nowPlaying.value?.episode.audioUrl,
        Uri.file('/music/Podcasts/Archive Talk/ep2.mp3'),
      );
      expect(find.byType(MiniPlayer), findsOneWidget);
    },
  );

  testWidgets(
    'a new install asks nothing, and the settings give the folder',
    (
      tester,
    ) async {
      final folder = FakeFolderAccess(granted: false)..picked = RootFolder('/music/Podcasts');
      await pumpApp(
        tester,
        folderAccess: folder,
        library: (db) => fakeLibrary(
          db: db,
          folder: MemoryFolderPreference(),
          folderAccess: folder,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      expect(find.byType(SetupCard), findsNothing);
      expect(
        find.textContaining('choose a folder of audio files in the settings'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Podcasts folder'), 200);
      expect(find.text('Not chosen'), findsOneWidget);
      await tester.tap(find.text('Podcasts folder'));
      await tester.pumpAndSettle();
      // The page explains, and the button asks.
      expect(
        find.text('Choose the folder'),
        findsOneWidget,
      );
      expect(
        find.text('Stop using this folder'),
        findsNothing,
      );
      await tester.tap(find.text('Choose a folder'));
      await tester.pumpAndSettle();
      expect(
        find.text('/music/Podcasts'),
        findsOneWidget,
      );
      expect(
        find.text('Change the folder'),
        findsOneWidget,
      );
      expect(
        find.text('Stop using this folder'),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.text('/music/Podcasts'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SetupCard), findsNothing);
      expect(find.text('Archive Talk'), findsWidgets);
    },
  );

  testWidgets(
    'a missing folder can be swapped for another',
    (tester) async {
      final scanner = FakeScanner(missing: {'/music/Podcasts'});
      final picked = <RootFolder?>[];
      await pumpApp(
        tester,
        library: (db) => fakeLibrary(db: db, scanner: scanner),
        pickFolder: ({initialDirectory}) async {
          picked.add(initialDirectory);
          scanner.shows = [localShowIn('/music/Elsewhere')];
          return Ok(RootFolder('/music/Elsewhere'));
        },
      );
      expect(
        find.text('Folder not found: /music/Podcasts'),
        findsOneWidget,
      );

      // The card opens the page of the folder, and its button asks.
      await tester.tap(find.text('Choose folder'));
      await tester.pumpAndSettle();
      expect(picked, isEmpty);
      expect(
        find.text('Folder not found'),
        findsOneWidget,
      );
      await tester.tap(find.text('Choose a folder'));
      await tester.pumpAndSettle();

      expect(picked, ['/music/Podcasts']);
      expect(scanner.scanned.last, '/music/Elsewhere');
      expect(
        find.text('Folder not found'),
        findsNothing,
      );
      expect(
        find.text('/music/Elsewhere'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SetupCard), findsNothing);
      expect(find.text('Archive Talk'), findsWidgets);
    },
  );

  testWidgets(
    'the button of the bar opens the settings, where the folder is chosen',
    (
      tester,
    ) async {
      final scanner = FakeScanner(shows: [localShow]);
      await pumpApp(
        tester,
        library: (db) => fakeLibrary(db: db, scanner: scanner),
        pickFolder: ({initialDirectory}) async => Ok(RootFolder('/music/Elsewhere')),
      );
      // No longer in the tabs' bars.
      expect(
        find.byTooltip('Downloads'),
        findsNothing,
      );
      expect(
        find.byTooltip('Choose folder'),
        findsNothing,
      );

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      // Storage does not count the files of the user.
      expect(
        find.text('No downloads'),
        findsOneWidget,
      );
      // The folder and the version are at the end of the list.
      await tester.scrollUntilVisible(find.text('Podkast Dev dev'), 200);
      // Not built by a `local:` build task: no version from a git tag.
      expect(
        find.text('Podkast Dev dev'),
        findsOneWidget,
      );
      expect(
        find.text('/music/Podcasts'),
        findsOneWidget,
      );
      await tester.tap(find.text('Podcasts folder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change the folder'));
      await tester.pumpAndSettle();
      expect(
        find.text('/music/Elsewhere'),
        findsOneWidget,
      );
      expect(scanner.scanned.last, '/music/Elsewhere');
    },
  );

  testWidgets(
    'the access taken back: a card leads to the folder',
    (
      tester,
    ) async {
      final folder = FakeFolderAccess(granted: false)..picked = RootFolder('/music/Podcasts');
      await pumpApp(
        tester,
        folderAccess: folder,
        library: (db) => fakeLibrary(
          db: db,
          folderAccess: folder,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      expect(
        find.textContaining('no more access to Podcasts'),
        findsOneWidget,
      );
      expect(find.text('Archive Talk'), findsNothing);

      await tester.tap(find.text('Choose folder'));
      await tester.pumpAndSettle();
      expect(
        find.text('No more access'),
        findsOneWidget,
      );
      expect(
        find.textContaining('cannot open /music/Podcasts'),
        findsOneWidget,
      );
      await tester.tap(find.text('Choose a folder'));
      await tester.pumpAndSettle();
      expect(
        find.text('No more access'),
        findsNothing,
      );
      expect(
        find.text('Change the folder'),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SetupCard), findsNothing);
      expect(find.text('Archive Talk'), findsWidgets);
    },
  );

  testWidgets(
    'the user stops using the folder: no podcasts, no card',
    (
      tester,
    ) async {
      final folder = FakeFolderAccess();
      await pumpApp(
        tester,
        folderAccess: folder,
        library: (db) => fakeLibrary(
          db: db,
          folderAccess: folder,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Podcasts folder'), 200);
      await tester.tap(find.text('Podcasts folder'));
      await tester.pumpAndSettle();
      final stop = find.widgetWithText(OutlinedButton, 'Stop using');

      await tester.tap(stop);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(folder.released, 0);

      await tester.tap(stop);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Stop using'));
      await tester.pumpAndSettle();
      expect(folder.released, 1);
      expect(stop, findsNothing);
      expect(
        find.text('Choose the folder'),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SetupCard), findsNothing);
      expect(find.text('Archive Talk'), findsNothing);
    },
  );

  testWidgets(
    'one list: the logo, then the search and the settings in the bar',
    (
      tester,
    ) async {
      await pumpApp(tester);

      expect(find.byType(NavigationBar), findsNothing);
      expect(
        find.byType(SegmentedButton<int>),
        findsNothing,
      );
      expect(find.byType(PageView), findsNothing);
      // No title: only the logo and the buttons, the settings last.
      expect(find.text('Podkast'), findsNothing);
      expect(find.text('Podcasts'), findsNothing);
      final places = [
        for (final part in [
          find.byType(AppLogo),
          find.byTooltip('Latest episodes'),
          find.byTooltip('Find podcasts'),
          find.byTooltip('Settings'),
        ])
          tester.getCenter(part).dx,
      ];
      expect(places, [...places]..sort());
      expect(
        find.byType(FloatingActionButton),
        findsNothing,
      );
      expect(
        find.textContaining('No podcasts yet'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the bar fits on a phone',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpApp(tester);

      expect(tester.takeException(), isNull);
      expect(
        find.byTooltip('Settings'),
        findsOneWidget,
      );
      expect(
        find.byTooltip('Find podcasts'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the folder card shows only when the folder needs it',
    (
      tester,
    ) async {
      await pumpApp(
        tester,
        library: (db) => fakeLibrary(
          db: db,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      expect(find.byType(SetupCard), findsNothing);
      expect(find.text('Archive Talk'), findsWidgets);
    },
  );

  testWidgets(
    'Latest episodes lists the subscriptions\' episodes',
    (
      tester,
    ) async {
      await pumpApp(tester);
      expect(
        find.descendant(
          matching: find.byIcon(Icons.crisis_alert_outlined),
          of: find.byTooltip('Latest episodes'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Latest episodes'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No episodes yet'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      await openDartWeekly(tester); // Subscribes.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Latest episodes'));
      await tester.pumpAndSettle();

      expect(
        find.text('Null safety deep dive'),
        findsOneWidget,
      );
      expect(
        find.text('Records and patterns'),
        findsOneWidget,
      );
      // Each with its podcast.
      expect(
        find.textContaining('Dart Weekly ·'),
        findsNWidgets(2),
      );
    },
  );

  testWidgets(
    'Latest episodes: the selection of the page of a podcast, also for '
    'episodes of two podcasts',
    (tester) async {
      final app = await pumpApp(tester);
      final other = Podcast(
        feedUrl: FeedUrl(
          Uri.parse(
            'https://example.com/other.xml',
          ),
        ),
        title: 'Other Show',
      );
      await openDartWeekly(tester); // Subscribes.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await app.subscriptions.subscribe(other);
      // The identifier of an episode of Dart Weekly, in another feed.
      final talk = Episode(
        audioUrl: AudioUrl(
          Uri.parse(
            'https://example.com/talk.mp3',
          ),
        ),
        guid: nullSafetyEpisode.guid,
        title: 'The newest talk',
      );
      final item = PodcastEpisode(other, talk);
      await app.db
          .into(app.db.episodes)
          .insert(
            EpisodesCompanion.insert(
              audioUrl: '${talk.audioUrl}',
              episodeKey: item.key.value,
              feedOrder: 0,
              feedUrl: '${other.feedUrl}',
              firstSeenAt: DateTime.utc(2026, 11, 25),
              guid: talk.guid.value,
              publishedAt: Value(DateTime.utc(2026, 11, 25)),
              title: talk.title,
            ),
          );
      await tester.tap(find.byTooltip('Latest episodes'));
      await tester.pumpAndSettle();
      await tester.episode(talk.title).longPress();
      expect(find.text('1 selected'), findsOneWidget);
      await tester.episode('Null safety deep dive').longPress();
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(find.byTooltip('Mark as played'));
      await tester.pumpAndSettle();
      expect(
        find.text('2 episodes marked as played'),
        findsOneWidget,
      );
      expect(
        find.textContaining('selected'),
        findsNothing,
      );
      final history = app.playback.history;
      expect(
        history.progressOf(item)?.isFinished,
        isTrue,
      );
      expect(
        history
            .progressOf(
              PodcastEpisode(
                dartPodcast,
                nullSafetyEpisode,
              ),
            )
            ?.isFinished,
        isTrue,
      );
      expect(
        history.progressOf(
          PodcastEpisode(
            dartPodcast,
            olderEpisode,
          ),
        ),
        isNull,
      );

      // Back ends the selection first.
      await tester.episode('Records and patterns').longPress();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.textContaining('selected'),
        findsNothing,
      );
      expect(
        find.text('Latest episodes'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Latest episodes that cannot be read say so, with a new try and '
    'no endless loader',
    (tester) async {
      final app = await pumpApp(tester);
      await app.db.customStatement('DROP TABLE episodes');
      await tester.tap(find.byTooltip('Latest episodes'));
      await tester.pumpAndSettle();
      expect(
        find.text('Can’t load episodes.'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Updating'),
        findsNothing,
      );

      // A new try reads again: the table is back.
      await app.db.createMigrator().createTable(app.db.episodes);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No episodes yet'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the refresh disc is the whole icon, with no dark edge',
    (
      tester,
    ) async {
      await pumpApp(
        tester,
        library: (db) => fakeLibrary(
          db: db,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      // While the finger pulls: the refresh of the fakes ends at once.
      final pull = await tester.startGesture(tester.getCenter(find.text('Archive Talk').first));
      for (var i = 0; i < 10; i++) {
        await pull.moveBy(const Offset(0, 20));
        await tester.pump();
      }

      final logo = find.descendant(
        matching: find.byType(AppLogo),
        of: find.byType(SpinningRefresh),
      );
      expect(
        tester.getSize(logo),
        const Size.square(SpinningRefresh.size),
      );
      final disc = tester.widget<Material>(
        find
            .ancestor(
              matching: find.byType(Material),
              of: logo,
            )
            .first,
      );
      expect(disc.color, AppLogo.color);
      await pull.up();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'the theme of the apps, in purple, light and dark',
    (
      tester,
    ) async {
      await pumpApp(tester);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      for (final (theme, brightness) in [
        (app.theme, Brightness.light),
        (app.darkTheme, Brightness.dark),
      ]) {
        expect(
          theme,
          appTheme(
            brightness: brightness,
            seed: Colors.deepPurple,
          ),
        );
      }
    },
  );
}
