/// Downloads and files of the user, from one screen to another.
library;

import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/podcast_tile_marks.dart';
import 'package:shared_testing/support/real_time_tester.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';
import '../support/real_downloads.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<void> openStorage(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Storage'));
    await tester.pumpAndSettle();
  }

  /// The tile of Dart Weekly with the folder mark.
  final markedTile = find.ancestor(
    matching: find.byTooltip('Dart Weekly'),
    of: find.byType(LocalMark),
  );

  testWidgets(
    'Storage opens from the settings, on the newest first each time',
    (tester) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
        subscribed: [dartPodcast],
      );
      await download(tester, app, nullSafetyEpisode);
      await download(tester, app, olderEpisode);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(
        find.text('2 episodes · 2 KB'),
        findsOneWidget,
      );
      await tester.tap(find.text('Storage'));
      await tester.pumpAndSettle();
      expect(
        find.text('Null safety deep dive'),
        findsOneWidget,
      );
      // No compact player here, as in the settings.
      expect(find.byType(MiniPlayer), findsNothing);

      // The order is not kept: the button offers the same one again.
      await tester.tap(find.byTooltip('By podcast'));
      await tester.pumpAndSettle();
      expect(
        find.byTooltip('By podcast'),
        findsNothing,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Storage'));
      await tester.pumpAndSettle();
      expect(
        find.byTooltip('By podcast'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'one tile for a podcast and its folder; unsubscribing asks, and '
    'can keep the files, in a tile of their own',
    (tester) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      await openDartWeekly(tester); // Subscribes.
      await download(tester, app, nullSafetyEpisode);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(markedTile, findsOneWidget);
      // One tile, not two: no artwork, so its title is in it.
      expect(find.text('Dart Weekly'), findsOneWidget);

      await tester.tap(markedTile);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
      await tester.pumpAndSettle();
      expect(
        find.text('Keep the downloaded episode?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(app.subscriptions.podcasts, hasLength(1));

      await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();
      expect(app.subscriptions.podcasts, isEmpty);
      // A file of the user now: not in Storage.
      expect(app.downloads.all, isEmpty);
      expect(nullSafetyFile(app).existsSync(), isTrue);
    },
  );

  testWidgets(
    'a file of the user has no way to go: not in Storage, not in '
    'its menu, not in a selection',
    (tester) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      final mine = File('${app.root}/My talks/mine.mp3');
      await tester.runAsync(() async {
        mine.parent.createSync();
        mine.writeAsBytesSync([1, 2]);
        unawaited(app.library.rescan());
      });
      await tester.waitUntil(
        'the file is there',
        () => app.library.files.length == 1,
      );
      await tester.pumpAndSettle();

      await openStorage(tester);
      expect(find.text('mine'), findsNothing);
      expect(
        find.textContaining('No downloads.'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('My talks').first);
      await tester.pumpAndSettle();
      // No feed is known.
      expect(find.text('Subscribe'), findsNothing);
      await tester.episode('mine').openMenu();
      expect(
        find.text('Mark as played'),
        findsOneWidget,
      );
      expect(
        find.text('Delete from phone'),
        findsNothing,
      );
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      await tester.episode('mine').longPress();
      final delete = tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.delete_outline));
      expect(delete.onPressed, isNull);
      expect(mine.existsSync(), isTrue);
    },
  );

  testWidgets(
    'the page of a folder that names its feed subscribes again: '
    'its downloads can go again',
    (tester) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      await openDartWeekly(tester);
      await download(tester, app, nullSafetyEpisode);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dart Weekly').first);
      await tester.pumpAndSettle();
      await tester.episode('Null safety deep dive').openMenu();
      expect(
        find.text('Delete from phone'),
        findsNothing,
      );
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
      await tester.pumpAndSettle();
      expect(
        app.subscriptions.isSubscribed(dartPodcast.feedUrl),
        isTrue,
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Subscribed'),
        findsOneWidget,
      );
      await tester.episode('Null safety deep dive').openMenu();
      expect(
        find.text('Delete from phone'),
        findsOneWidget,
      );
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      // One tile again: the online podcast.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(markedTile, findsOneWidget);
    },
  );
}
