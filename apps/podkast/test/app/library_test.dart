/// The podcast list: subscriptions and the folder on the device.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/local/local_library.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/app_logo.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/settings_screen.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/setup_card.dart';
import 'package:shared_ui/spinning_refresh.dart';

import '../support/app_harness.dart';
import '../support/fake_folder.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('one grid: subscriptions and the folder, sorted, counted', (
    tester,
  ) async {
    await pumpApp(
      tester,
      library: (db) => fakeLibrary(
        db: db,
        scanner: FakeScanner(shows: [localShow]),
      ),
    );
    expect(find.text('Podcasts'), findsOneWidget);
    Finder count(String n) =>
        find.descendant(matching: find.text(n), of: find.byType(AppBar));
    expect(count('1'), findsOneWidget);
    await openDartWeekly(tester); // Subscribes.
    // Back home (podcast page, then Find podcasts).
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(count('2'), findsOneWidget);
    // By title, wherever the episodes come from.
    final tiles = find.byType(Tooltip);
    final titles = [
      for (final tile in tester.widgetList<Tooltip>(tiles))
        if (tile.message case final message?) message.split(' · ').first,
    ].where((t) => t == 'Archive Talk' || t == 'Dart Weekly').toList();
    expect(titles, ['Archive Talk', 'Dart Weekly']);
  });

  testWidgets('a folder\'s shows are listed and play their files', (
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

    expect(find.text('Podcasts'), findsOneWidget);
    expect(find.text('Archive Talk'), findsWidgets);

    await tester.tap(find.text('Archive Talk').first);
    await tester.pumpAndSettle();
    expect(find.text('55 min'), findsOneWidget);

    await tester.tap(find.text('Old episode 2'));
    await tester.pumpAndSettle();
    expect(playback.calls, [
      'playEpisode /music/Podcasts/Archive Talk/ep2.mp3',
    ]);
    expect(
      playback.nowPlaying.value?.episode.audioUrl,
      Uri.file('/music/Podcasts/Archive Talk/ep2.mp3'),
    );
    expect(find.byType(MiniPlayer), findsOneWidget);
  });

  testWidgets('asks for access to the folder, then shows its podcasts', (
    tester,
  ) async {
    final permission = FakePermission(LocalAccess.denied);
    await pumpApp(
      tester,
      library: (db) => fakeLibrary(
        db: db,
        permission: permission,
        scanner: FakeScanner(shows: [localShow]),
      ),
    );

    expect(
      find.textContaining('needs access to your audio files'),
      findsOneWidget,
    );
    await tester.tap(find.text('Allow access'));
    await tester.pumpAndSettle();

    expect(permission.requests, 1);
    expect(find.text('Archive Talk'), findsWidgets);
  });

  testWidgets('a missing folder can be swapped for another', (tester) async {
    final scanner = FakeScanner(missing: {'/music/Podcasts'});
    final picked = <String?>[];
    await pumpApp(
      tester,
      library: (db) => fakeLibrary(db: db, scanner: scanner),
      pickFolder: ({initialDirectory}) async {
        picked.add(initialDirectory);
        scanner.shows = [localShowIn('/music/Elsewhere')];
        return '/music/Elsewhere';
      },
    );
    expect(find.text('Folder not found: /music/Podcasts'), findsOneWidget);

    // The card shows the line of the settings, and the line asks.
    await tester.tap(find.text('Choose folder'));
    await tester.pumpAndSettle();
    expect(picked, isEmpty);
    await tester.tap(find.byKey(SettingsScreen.folderLine).hitTestable());
    await tester.pumpAndSettle();

    expect(picked, ['/music/Podcasts']);
    expect(scanner.scanned.last, '/music/Elsewhere');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SetupCard), findsNothing);
    expect(find.text('Archive Talk'), findsWidgets);
  });

  testWidgets('the logo opens the settings, where the folder is chosen', (
    tester,
  ) async {
    final scanner = FakeScanner(shows: [localShow]);
    await pumpApp(
      tester,
      library: (db) => fakeLibrary(db: db, scanner: scanner),
      pickFolder: ({initialDirectory}) async => '/music/Elsewhere',
    );
    // No longer in the tabs' bars.
    expect(find.byTooltip('Downloads'), findsNothing);
    expect(find.byTooltip('Choose folder'), findsNothing);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing downloaded'), findsOneWidget);
    // The folder and the version are at the end of the list.
    await tester.scrollUntilVisible(find.text('Podkast Dev dev'), 200);
    // Not built by a `local:` build task: no version from a git tag.
    expect(find.text('Podkast Dev dev'), findsOneWidget);
    expect(find.text('/music/Podcasts'), findsOneWidget);
    await tester.tap(find.text('Podcasts folder'));
    await tester.pumpAndSettle();
    expect(find.text('/music/Elsewhere'), findsOneWidget);
    expect(scanner.scanned.last, '/music/Elsewhere');
  });

  testWidgets('the same folder again gives its images, and forgets nothing', (
    tester,
  ) async {
    const hint = 'Choose this folder once to show its cover images';
    final folder = FakeFolderAccess(granted: false)..picked = '/music/Podcasts';
    final scanner = FakeScanner(shows: [localShow]);
    final app = await pumpApp(
      tester,
      folderAccess: folder,
      library: (db) => fakeLibrary(db: db, scanner: scanner),
    );
    final item = PodcastEpisode(localShow.podcast, localShow.episodes.single);
    await app.playback.history.record(
      item,
      position: const Duration(minutes: 3),
    );
    final scans = scanner.scanned.length;

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Podcasts folder'), 200);
    expect(find.textContaining(hint), findsOneWidget);

    await tester.tap(find.text('Podcasts folder'));
    await tester.pumpAndSettle();
    expect(find.textContaining(hint), findsNothing);
    expect(find.text('/music/Podcasts'), findsOneWidget);
    expect(scanner.scanned, hasLength(scans + 1));
    expect(app.playback.history.progressOf(item), isNotNull);
  });

  testWidgets('one list: logo, "Podcasts" and search in the bar', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(SegmentedButton<int>), findsNothing);
    expect(find.byType(PageView), findsNothing);
    // Logo, then the title (no app name), on one line.
    expect(find.text('Podkast'), findsNothing);
    final logo = find.byType(AppLogo);
    final title = find.text('Podcasts');
    expect(tester.getCenter(title).dy, closeTo(tester.getCenter(logo).dy, 2));
    expect(tester.getTopRight(logo).dx, lessThan(tester.getTopLeft(title).dx));
    // A search icon (only) to find more.
    expect(find.byTooltip('Find podcasts'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.textContaining('No podcasts yet'), findsOneWidget);
  });

  testWidgets('the bar fits on a phone', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpApp(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Podcasts'), findsOneWidget);
    expect(find.byTooltip('Find podcasts'), findsOneWidget);
  });

  testWidgets('the folder card shows only when the folder needs it', (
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
  });

  testWidgets('Latest episodes lists the subscriptions\' episodes', (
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
    expect(find.textContaining('No episodes yet'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await openDartWeekly(tester); // Subscribes.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Latest episodes'));
    await tester.pumpAndSettle();

    expect(find.text('Null safety deep dive'), findsOneWidget);
    expect(find.text('Records and patterns'), findsOneWidget);
    // Each with its podcast.
    expect(find.textContaining('Dart Weekly ·'), findsNWidgets(2));
  });

  testWidgets('Latest episodes that cannot be read say so, with no endless '
      'loader', (tester) async {
    final app = await pumpApp(tester);
    await app.db.customStatement('DROP TABLE episodes');
    await tester.tap(find.byTooltip('Latest episodes'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load episodes.'), findsOneWidget);
    expect(find.bySemanticsLabel('Updating'), findsNothing);
  });

  testWidgets('the refresh disc is the whole icon, with no dark edge', (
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
    final pull = await tester.startGesture(
      tester.getCenter(find.text('Archive Talk').first),
    );
    for (var i = 0; i < 10; i++) {
      await pull.moveBy(const Offset(0, 20));
      await tester.pump();
    }

    final logo = find.descendant(
      matching: find.byType(AppLogo),
      of: find.byType(SpinningRefresh),
    );
    expect(tester.getSize(logo), const Size.square(SpinningRefresh.size));
    final disc = tester.widget<Material>(
      find.ancestor(matching: find.byType(Material), of: logo).first,
    );
    expect(disc.color, AppLogo.color);
    await pull.up();
    await tester.pumpAndSettle();
  });

  testWidgets('the theme of the apps, in purple, light and dark', (
    tester,
  ) async {
    await pumpApp(tester);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    for (final (theme, brightness) in [
      (app.theme!, Brightness.light),
      (app.darkTheme!, Brightness.dark),
    ]) {
      expect(theme, appTheme(brightness: brightness, seed: Colors.deepPurple));
    }
  });
}
