/// Storage: the downloads, and the ways to delete them.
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
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/podcast/episode_tile.dart';
import 'package:podkast/src/ui/storage_screen.dart';
import 'package:shared_testing/real_time.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';
import '../support/real_downloads.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final nullSafety = find.text('Null safety deep dive');
  final records = find.text('Records and patterns');

  /// Storage alone, empty, with a subscription to Dart Weekly.
  Future<TestApp> pumpStorage(WidgetTester tester, {http.Client? downloadClient}) {
    return pumpApp(
      tester,
      app: screenAlone(const StorageScreen()),
      downloadClient: downloadClient ?? okServer,
      realFolder: true,
      subscribed: [dartPodcast],
    );
  }

  /// Storage with the files of the two episodes of Dart Weekly.
  Future<TestApp> pumpStorageWithTwo(WidgetTester tester) async {
    final app = await pumpStorage(tester);
    await download(tester, app, nullSafetyEpisode);
    await download(tester, app, olderEpisode);
    return app;
  }

  testWidgets(
    'Storage lists the files; a swipe deletes one',
    (tester) async {
      final app = await pumpStorage(tester);
      final playback = app.playback;
      await download(tester, app, nullSafetyEpisode);
      await download(tester, app, olderEpisode);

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
        recordsFile(app),
      );
      expect(app.downloads.all, hasLength(1));
    },
  );

  testWidgets(
    '"Undo" after a swipe in Storage keeps the file',
    (tester) async {
      final app = await pumpStorage(tester);
      await download(tester, app, nullSafetyEpisode);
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
      final app = await pumpStorage(
        tester,
        downloadClient: MockClient.streaming(
          (_, _) async => http.StreamedResponse(body.stream, 200, contentLength: 2048),
        ),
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
      final app = await pumpStorage(
        tester,
        downloadClient: MockClient.streaming(
          (_, _) async => http.StreamedResponse(body.stream, 200, contentLength: 1024),
        ),
      );
      final item = PodcastEpisode(dartPodcast, nullSafetyEpisode);
      await tester.runAsync(() async {
        unawaited(app.downloads.download(item));
      });
      await tester.waitFor(nullSafety);
      await tester.longPress(nullSafety);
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
      final app = await pumpStorage(tester);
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
    },
  );

  testWidgets(
    'a long press in Storage selects; Delete does not ask, and deletes '
    'the selected file once the message is gone',
    (tester) async {
      final app = await pumpStorageWithTwo(tester);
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
        recordsFile(app),
      );
      expect(nullSafetyFile(app).existsSync(), isTrue);
    },
  );

  testWidgets(
    'two long presses in Storage select the range; "Undo" brings back all '
    'the deleted files',
    (tester) async {
      final app = await pumpStorageWithTwo(tester);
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
      final app = await pumpStorageWithTwo(tester);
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
        recordsFile(app).existsSync(),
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
    'a delete of the full list in Storage leaves the files of the user',
    (tester) async {
      final app = await pumpStorage(tester);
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
}
