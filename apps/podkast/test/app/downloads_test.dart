/// Downloading episodes into the folder, from a podcast's page to Storage.
library;

import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/podcast/episode_tile.dart';
import 'package:podkast/src/ui/podcast_tile_marks.dart';
import 'package:podkast/src/ui/progress_play_button.dart';
import 'package:shared_testing/real_time.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// A server that serves 1 KB of audio.
  final okServer = MockClient((_) async => http.Response.bytes(List.filled(1024, 7), 200));

  /// Downloads [episode] of Dart Weekly in real time.
  Future<void> download(
    WidgetTester tester,
    TestApp app,
    Episode episode,
  ) async {
    var finished = false;
    await tester.runAsync(() async {
      unawaited(app.downloads.download(PodcastEpisode(dartPodcast, episode)).whenComplete(() => finished = true));
    });
    await tester.waitUntil('the download ends', () => finished);
    await tester.pumpAndSettle();
  }

  /// Subscribes to Dart Weekly, then goes back to the library.
  Future<void> followDartWeekly(WidgetTester tester) async {
    await openDartWeekly(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  /// The "Undo" message goes away, then [file].
  Future<void> waitForDelete(
    WidgetTester tester,
    File file,
  ) async {
    expect(
      find.text('1 episode deleted'),
      findsOneWidget,
    );
    expect(file.existsSync(), isTrue);
    await tester.pump(const Duration(seconds: 5));
    await tester.waitUntil(
      'the file is deleted',
      () => !file.existsSync(),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('1 episode deleted'),
      findsNothing,
    );
  }

  File nullSafetyFile(TestApp app) {
    return File('${app.root}/Dart Weekly/2026-11-20 - Null safety deep dive.mp3');
  }

  Future<void> openStorage(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Storage'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a small ring while downloading, then the icon; the date and '
    'duration stay',
    (tester) async {
      final body = StreamController<List<int>>();
      final app = await pumpApp(
        tester,
        downloadClient: MockClient.streaming(
          (_, _) async => http.StreamedResponse(body.stream, 200, contentLength: 2048),
        ),
        realFolder: true,
      );
      await openDartWeekly(tester);
      final item = PodcastEpisode(dartPodcast, nullSafetyEpisode);

      // Started in real time (file I/O), not awaited: it ends with the body.
      await tester.runAsync(() async {
        unawaited(app.downloads.download(item));
      });
      await tester.runAsync(() async => body.add(List.filled(1024, 7)));
      await tester.waitUntil(
        'the download has a part of its file',
        () => (app.downloads.infoFor(item)?.progress ?? 0) > 0,
      );
      await tester.pumpAndSettle();
      final ring = tester.widget<ProgressRing>(
        find.descendant(
          matching: find.byType(ProgressRing),
          of: find.byTooltip('Downloading · 50 %'),
        ),
      );
      expect(ring.fraction, 0.5);
      expect(
        find.textContaining('20 Nov 2026 · 42 min'),
        findsOneWidget,
      );

      await tester.runAsync(() async {
        body.add(List.filled(1024, 7));
        unawaited(body.close());
      });
      await tester.waitUntil(
        'the download is done',
        () => app.downloads.infoFor(item)?.isDone ?? false,
      );
      await tester.pumpAndSettle();
      expect(
        find.byIcon(Icons.download_done),
        findsOneWidget,
      );
      expect(
        find.textContaining('20 Nov 2026 · 42 min'),
        findsOneWidget,
      );
      // In the folder, under the name that the app gives.
      expect(
        File('${app.root}/Dart Weekly/2026-11-20 - Null safety deep dive.mp3').existsSync(),
        isTrue,
      );
    },
  );

  testWidgets(
    'Storage lists the files, from the settings; a swipe deletes '
    'one',
    (tester) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      await followDartWeekly(tester);
      final playback = app.playback;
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
        find.text('2 episodes · 2 KB'),
        findsOneWidget,
      );
      expect(
        find.text('Null safety deep dive'),
        findsOneWidget,
      );
      expect(
        find.text('Records and patterns'),
        findsOneWidget,
      );

      // No compact player here, as in the settings.
      expect(find.byType(MiniPlayer), findsNothing);
      expect(
        find.byType(DownloadBadge),
        findsNWidgets(2),
      );

      // A tap plays nothing: the list is to free up space.
      final calls = playback.calls.length;
      await tester.tap(find.text('Records and patterns'));
      await tester.pumpAndSettle();
      expect(playback.calls, hasLength(calls));
      expect(find.byType(PlayerScreen), findsNothing);

      // A swipe deletes the file, once the message is gone.
      await tester.drag(
        find.text('Records and patterns'),
        const Offset(-500, 0),
      );
      await tester.waitUntil(
        'one download is left',
        () => app.downloads.all.length == 1,
      );
      await tester.pumpAndSettle();
      expect(app.downloads.all, hasLength(1));
      expect(
        find.text('1 episode · 1 KB'),
        findsOneWidget,
      );
      await waitForDelete(
        tester,
        File('${app.root}/Dart Weekly/2026-11-13 - Records and patterns.mp3'),
      );
      expect(app.downloads.all, hasLength(1));
    },
  );

  testWidgets(
    '"Undo" after a swipe in Storage keeps the file',
    (tester) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      await followDartWeekly(tester);
      await download(tester, app, nullSafetyEpisode);
      await openStorage(tester);
      final row = find.text('Null safety deep dive');

      await tester.drag(row, const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(row, findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(nullSafetyFile(app).existsSync(), isTrue);

      // It can be swiped again.
      await tester.drag(row, const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(row, findsNothing);
      await waitForDelete(tester, nullSafetyFile(app));
    },
  );

  testWidgets(
    'a swipe on a running download stops it',
    (tester) async {
      final body = StreamController<List<int>>();
      final app = await pumpApp(
        tester,
        downloadClient: MockClient.streaming(
          (_, _) async => http.StreamedResponse(body.stream, 200, contentLength: 2048),
        ),
        realFolder: true,
      );
      final item = PodcastEpisode(dartPodcast, nullSafetyEpisode);
      await tester.runAsync(() async {
        unawaited(app.downloads.download(item));
      });
      await tester.runAsync(() async => body.add(List.filled(1024, 7)));
      await tester.waitUntil(
        'the download has a part of its file',
        () => (app.downloads.infoFor(item)?.progress ?? 0) > 0,
      );
      await tester.pumpAndSettle();
      await openStorage(tester);
      expect(
        find.textContaining('Downloading · 50 %'),
        findsOneWidget,
      );

      await tester.drag(
        find.text('Null safety deep dive'),
        const Offset(500, 0),
      );
      await tester.waitUntil(
        'no download is left',
        () => app.downloads.all.isEmpty,
      );
      await tester.pumpAndSettle();
      expect(app.downloads.all, isEmpty);
      expect(
        find.textContaining('No downloads.'),
        findsOneWidget,
      );
      await tester.runAsync(() => body.close());
    },
  );

  testWidgets(
    'a selected download that ends leaves the selection',
    (
      tester,
    ) async {
      final body = StreamController<List<int>>();
      final app = await pumpApp(
        tester,
        downloadClient: MockClient.streaming(
          (_, _) async => http.StreamedResponse(body.stream, 200, contentLength: 1024),
        ),
        realFolder: true,
      );
      await followDartWeekly(tester);
      final item = PodcastEpisode(dartPodcast, nullSafetyEpisode);
      await tester.runAsync(() async {
        unawaited(app.downloads.download(item));
      });
      await openStorage(tester);
      await tester.longPress(find.text('Null safety deep dive'));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);

      await tester.runAsync(() async {
        body.add(List.filled(1024, 7));
        // Not awaited: it ends with the download, which needs frames.
        unawaited(body.close());
      });
      await tester.waitUntil(
        'the download is done',
        () => app.downloads.infoFor(item)?.isDone ?? false,
      );
      await tester.pumpAndSettle();

      // Its row is now a file of the folder.
      expect(
        find.text('Null safety deep dive'),
        findsOneWidget,
      );
      expect(
        find.textContaining('selected'),
        findsNothing,
      );
      await tester.longPress(find.text('Null safety deep dive'));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
    },
  );

  testWidgets(
    'Storage opens on the newest first; a button sorts by podcast',
    (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      await followDartWeekly(tester);
      // A file of another podcast, downloaded after.
      await download(tester, app, olderEpisode);
      Future<void> addOther() async {
        final other = FeedUrl(
          Uri.parse(
            'https://example.com/a-show.xml',
          ),
        );
        final path = '${app.root}/A Show/mine.mp3';
        Directory('${app.root}/A Show').createSync();
        File('${app.root}/A Show/.podkast.json').writeAsStringSync('{"feedUrl": "$other"}');
        File(path).writeAsBytesSync([1, 2]);
        File(path).setLastModifiedSync(DateTime.now().add(const Duration(hours: 1)));
        await app.subscriptions.subscribe(Podcast(feedUrl: other, title: 'A Show'));
        await app.db
            .into(app.db.downloadedFiles)
            .insert(
              DownloadedFilesCompanion.insert(
                path: path,
              ),
            );
        await app.library.rescan();
      }

      // Not awaited: it ends with frames, in waitUntil.
      await tester.runAsync(() async => unawaited(addOther()));
      await tester.waitUntil(
        'two downloads are there',
        () => app.downloads.all.length == 2,
      );
      await tester.pumpAndSettle();
      await openStorage(tester);

      double top(String text) {
        return tester.getTopLeft(find.text(text)).dy;
      }

      expect(
        top('mine'),
        lessThan(top('Records and patterns')),
      );

      await tester.tap(find.byTooltip('By podcast'));
      await tester.pumpAndSettle();
      // The grid has Dart Weekly first: its folder came first.
      expect(
        top('Records and patterns'),
        lessThan(top('mine')),
      );
      expect(
        find.byTooltip('Newest first'),
        findsOneWidget,
      );

      // Not kept: the next opening is the newest first again.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Storage'));
      await tester.pumpAndSettle();
      expect(
        top('mine'),
        lessThan(top('Records and patterns')),
      );
    },
  );

  /// Opens Storage with the files of the two episodes of Dart Weekly.
  Future<TestApp> openStorageWithTwo(WidgetTester tester) async {
    final app = await pumpApp(
      tester,
      downloadClient: okServer,
      realFolder: true,
    );
    await followDartWeekly(tester);
    await download(tester, app, nullSafetyEpisode);
    await download(tester, app, olderEpisode);
    await openStorage(tester);
    return app;
  }

  final nullSafety = find.text('Null safety deep dive');
  final records = find.text('Records and patterns');

  testWidgets(
    'a long press in Storage selects; Delete does not ask, and deletes '
    'the selected file once the message is gone',
    (tester) async {
      final app = await openStorageWithTwo(tester);
      expect(find.text('Delete all'), findsNothing);

      await tester.longPress(records);
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      // The marks of the page of a podcast.
      expect(
        find.byIcon(Icons.check_circle),
        findsOneWidget,
      );
      expect(
        find.byIcon(Icons.radio_button_unchecked),
        findsOneWidget,
      );
      await tester.tap(nullSafety);
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);
      await tester.tap(nullSafety);
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete from phone'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('1 selected'), findsNothing);
      expect(records, findsNothing);
      expect(nullSafety, findsOneWidget);
      await waitForDelete(
        tester,
        File('${app.root}/Dart Weekly/2026-11-13 - Records and patterns.mp3'),
      );
      expect(nullSafetyFile(app).existsSync(), isTrue);
    },
  );

  testWidgets(
    'two long presses in Storage select the range; "Undo" brings back all '
    'the deleted files',
    (tester) async {
      final app = await openStorageWithTwo(tester);
      await tester.longPress(records);
      await tester.pumpAndSettle();
      await tester.longPress(nullSafety);
      await tester.pumpAndSettle();
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete from phone'));
      await tester.pumpAndSettle();
      expect(app.downloads.all, isEmpty);
      expect(
        find.text('2 episodes deleted'),
        findsOneWidget,
      );
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(app.downloads.all, hasLength(2));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(nullSafetyFile(app).existsSync(), isTrue);
    },
  );

  testWidgets(
    'two swipes one after the other: one message for the two, and "Undo" '
    'brings the two back',
    (tester) async {
      final app = await openStorageWithTwo(tester);
      await tester.drag(records, const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(
        find.text('1 episode deleted'),
        findsOneWidget,
      );
      await tester.drag(nullSafety, const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(
        find.text('1 episode deleted'),
        findsNothing,
      );
      expect(
        find.text('2 episodes deleted'),
        findsOneWidget,
      );
      // The first message is gone, not its file.
      expect(
        File('${app.root}/Dart Weekly/2026-11-13 - Records and patterns.mp3').existsSync(),
        isTrue,
      );

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(records, findsOneWidget);
      expect(nullSafety, findsOneWidget);

      // With no undo, the two files go.
      await tester.drag(records, const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.drag(nullSafety, const Offset(-500, 0));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.waitUntil(
        'the two files are deleted',
        () => Directory('${app.root}/Dart Weekly').listSync().every((file) => !file.path.endsWith('.mp3')),
      );
      await tester.pumpAndSettle();
      expect(app.downloads.all, isEmpty);
    },
  );

  testWidgets(
    'Back, the cross, or unselecting all ends selecting in Storage',
    (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      await followDartWeekly(tester);
      await download(tester, app, olderEpisode);
      await openStorage(tester);
      final row = find.text('Records and patterns');
      for (final end in [
        () => tester.tap(row),
        () => tester.tap(find.byTooltip('End selection')),
        () => tester.binding.handlePopRoute(),
      ]) {
        await tester.longPress(row);
        await tester.pumpAndSettle();
        expect(find.text('1 selected'), findsOneWidget);
        await end();
        await tester.pumpAndSettle();
        expect(
          find.textContaining('selected'),
          findsNothing,
        );
        // Still in Storage, and nothing is deleted.
        expect(find.text('Storage'), findsOneWidget);
        expect(row, findsOneWidget);
      }
    },
  );

  testWidgets(
    '"Delete from phone" in the menu of a downloaded episode',
    (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      await openDartWeekly(tester);
      await download(tester, app, nullSafetyEpisode);
      expect(
        find.byIcon(Icons.download_done),
        findsOneWidget,
      );
      expect(find.text('1 offline'), findsOneWidget);

      await tester.episode('Null safety deep dive').openMenu();
      await tester.tap(find.text('Delete from phone'));
      await tester.pumpAndSettle();
      expect(
        find.byIcon(Icons.download_done),
        findsNothing,
      );
      await waitForDelete(tester, nullSafetyFile(app));

      expect(
        find.byIcon(Icons.download_done),
        findsNothing,
      );
      expect(
        find.textContaining('offline'),
        findsNothing,
      );
      expect(app.downloads.all, isEmpty);
    },
  );

  /// The tile of Dart Weekly with the folder mark.
  final markedTile = find.ancestor(
    matching: find.byTooltip('Dart Weekly'),
    of: find.byType(LocalMark),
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
    'unsubscribing can delete the downloads, not the files of the '
    'user',
    (tester) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      await openDartWeekly(tester);
      await download(tester, app, nullSafetyEpisode);
      await download(tester, app, olderEpisode);
      final mine = File('${app.root}/Dart Weekly/mine.mp3')..writeAsBytesSync([1]);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
      await tester.pumpAndSettle();
      expect(
        find.text('Keep the 2 downloaded episodes?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Delete'));
      await tester.waitUntil(
        'the user is not subscribed',
        () => app.subscriptions.podcasts.isEmpty,
      );
      await tester.pumpAndSettle();

      expect(
        nullSafetyFile(app).existsSync(),
        isFalse,
      );
      expect(mine.existsSync(), isTrue);
    },
  );

  testWidgets(
    '"Delete" in the selection of a podcast page has an undo',
    (tester) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      await openDartWeekly(tester);
      await download(tester, app, nullSafetyEpisode);

      await tester.episode('Null safety deep dive').longPress();
      await tester.tap(find.byTooltip('Delete from phone'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.textContaining('selected'),
        findsNothing,
      );
      expect(app.downloads.all, isEmpty);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(app.downloads.all, hasLength(1));

      await tester.episode('Null safety deep dive').longPress();
      await tester.tap(find.byTooltip('Delete from phone'));
      await tester.pumpAndSettle();
      await waitForDelete(tester, nullSafetyFile(app));
      expect(app.downloads.all, isEmpty);
    },
  );

  testWidgets(
    'a file of the folder that is no episode of the feed shows at '
    'the end of its page',
    (tester) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      await openDartWeekly(tester);
      await download(tester, app, nullSafetyEpisode);
      await tester.runAsync(() async {
        File('${app.root}/Dart Weekly/old talk.mp3').writeAsBytesSync([1]);
        unawaited(app.library.rescan());
      });
      await tester.waitUntil(
        'two downloads are there',
        () => app.library.files.length == 2,
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Other files on this phone'),
        findsOneWidget,
      );
      await tester.dragUntilVisible(
        find.text('old talk'),
        find.byType(CustomScrollView),
        const Offset(0, -200),
      );
      expect(find.text('old talk'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('old talk')).dy,
        greaterThan(tester.getTopLeft(find.text('Records and patterns')).dy),
      );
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
    'a delete of the full list in Storage leaves the files of the user',
    (tester) async {
      final app = await pumpApp(
        tester,
        downloadClient: okServer,
        realFolder: true,
      );
      await followDartWeekly(tester);
      await download(tester, app, nullSafetyEpisode);
      await tester.runAsync(() async {
        File('${app.root}/mine.mp3').writeAsBytesSync([1, 2]);
        unawaited(app.library.rescan());
      });
      await tester.waitUntil(
        'the two files are there',
        () => app.library.files.length == 2,
      );
      await tester.pumpAndSettle();
      await openStorage(tester);
      expect(find.text('mine'), findsNothing);

      await tester.longPress(nullSafety);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete from phone'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.waitUntil(
        'one file is left',
        () => app.library.files.length == 1,
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('No downloads.'),
        findsOneWidget,
      );
      expect(
        File('${app.root}/mine.mp3').existsSync(),
        isTrue,
      );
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
