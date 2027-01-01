/// The podcast list: subscriptions and the folder on the device.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/setup_card.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fake_folder.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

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
