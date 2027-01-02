/// The page of the subscriptions: export, import, and a link to share podcasts.
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/library/opml.dart';
import 'package:podkast/src/library/share_link.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/ui/shared_podcasts_screen.dart';
import 'package:podkast/src/ui/subscriptions_screen.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';
import 'package:shared_testing/support/real_time_tester.dart';
import 'package:shared_testing/support/test_folder.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';
import '../support/screen_alone.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory download;
  setUp(() => download = testFolder());

  testWidgets(
    'export writes the subscriptions into Download',
    (tester) async {
      await pumpApp(
        tester,
        app: screenAlone(const SubscriptionsScreen()),
        exportFolder: () async => download,
        subscribed: [dartPodcast],
      );

      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export now'));
      final exported = find.textContaining('1 podcast exported to');
      await tester.waitFor(exported);

      expect(exported, findsOneWidget);
      final file = download.listSync().single as File;
      expect(file.path, endsWith('.opml'));
      expect(
        valueOf(readOpml(file.readAsStringSync())).single.feedUrl,
        dartPodcast.feedUrl,
      );
    },
  );

  testWidgets(
    'export names the folder and the file',
    (tester) async {
      await pumpApp(
        tester,
        app: screenAlone(const SubscriptionsScreen()),
        exportFolder: () async => download,
        subscribed: [dartPodcast],
      );

      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export now'));
      await tester.waitFor(find.textContaining('exported to'));

      final folder = download.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      final name = download.listSync().single.uri.pathSegments.last;
      expect(
        find.text('1 podcast exported to $folder/$name.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'nothing to export without subscriptions',
    (tester) async {
      await pumpApp(
        tester,
        app: screenAlone(const SubscriptionsScreen()),
        exportFolder: () async => download,
      );
      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      expect(
        find.text('No subscriptions to export.'),
        findsOneWidget,
      );
      expect(download.listSync(), isEmpty);
    },
  );

  testWidgets(
    'import subscribes to the file\'s podcasts',
    (tester) async {
      final opml = writeOpml([dartPodcast], now: DateTime.utc(2026));
      final app = await pumpApp(
        tester,
        app: screenAlone(const SubscriptionsScreen()),
        pickTextFile: () async => Ok(opml),
      );

      await tester.tap(find.text('Choose a file'));
      await tester.pumpAndSettle();

      expect(
        find.text('1 podcast added.'),
        findsOneWidget,
      );
      expect(
        app.subscriptions.isSubscribed(dartPodcast.feedUrl),
        isTrue,
      );
    },
  );

  testWidgets(
    'import of another file: says so',
    (tester) async {
      await pumpApp(
        tester,
        app: screenAlone(const SubscriptionsScreen()),
        pickTextFile: () async => const Ok('<rss/>'),
      );
      await tester.tap(find.text('Choose a file'));
      await tester.pumpAndSettle();
      expect(
        find.text('Not an OPML file.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'import cancelled: nothing',
    (tester) async {
      final app = await pumpApp(
        tester,
        app: screenAlone(const SubscriptionsScreen()),
        pickTextFile: () async => const Ok(null),
      );
      await tester.tap(find.text('Choose a file'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(app.subscriptions.podcasts, isEmpty);
    },
  );

  group(
    'a link',
    () {
      final nova = Podcast(
        feedUrl: FeedUrl(Uri.parse('https://nova.example/feed')),
        title: 'Nova',
      );
      final paid = Podcast(
        feedUrl: FeedUrl(
          Uri.parse(
            'https://paid.example/feed?code=me',
          ),
        ),
        title: 'Paid',
      );

      String? clipboard;
      setUp(() {
        clipboard = null;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            switch (call.method) {
              case 'Clipboard.getData':
                return clipboard == null ? null : {'text': clipboard};
              case 'Clipboard.setData':
                clipboard = (call.arguments as Map)['text'] as String?;
            }
            return null;
          },
        );
      });
      tearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      Future<void> tapText(
        WidgetTester tester,
        String text,
      ) async {
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      testWidgets(
        'the link has the podcasts chosen, and no private one',
        (
          tester,
        ) async {
          final app = await pumpApp(
            tester,
            app: screenAlone(const SubscriptionsScreen()),
            feedLookup: FakeFeedLookup(listed: {dartPodcast.feedUrl, nova.feedUrl}),
          );
          for (final podcast in [dartPodcast, nova, paid]) {
            await app.subscriptions.subscribe(podcast);
          }
          await tapText(tester, 'Choose podcasts');

          expect(
            find.text('2 of 2 podcasts'),
            findsOneWidget,
          );
          expect(
            find.text('Not in the link'),
            findsOneWidget,
          );
          expect(
            find.widgetWithText(CheckboxListTile, 'Paid'),
            findsNothing,
          );
          expect(
            find.widgetWithText(ListTile, 'Paid'),
            findsWidgets,
          );

          await tester.tap(find.widgetWithText(CheckboxListTile, 'Nova').first);
          await tester.pumpAndSettle();
          expect(
            find.text('1 of 2 podcasts'),
            findsOneWidget,
          );
          await tapText(tester, 'Copy the link');

          expect(
            find.text('Link copied, with 1 podcast.'),
            findsOneWidget,
          );
          expect(
            valueOf(readShareLink(clipboard ?? '')),
            [dartPodcast],
          );
          expect(clipboard, contains('Paste the link'));
        },
      );

      testWidgets(
        'all or none; with none, no link to copy',
        (tester) async {
          final app = await pumpApp(
            tester,
            app: screenAlone(const SubscriptionsScreen()),
            feedLookup: FakeFeedLookup(listed: {dartPodcast.feedUrl, nova.feedUrl}),
          );
          await app.subscriptions.subscribe(dartPodcast);
          await app.subscriptions.subscribe(nova);
          await tapText(tester, 'Choose podcasts');

          await tapText(tester, 'Select none');
          expect(
            find.text('0 of 2 podcasts'),
            findsOneWidget,
          );
          await tapText(tester, 'Copy the link');
          expect(clipboard, isNull);

          await tapText(tester, 'Select all');
          await tapText(tester, 'Copy the link');
          expect(
            valueOf(readShareLink(clipboard ?? '')),
            hasLength(2),
          );
        },
      );

      testWidgets(
        'nothing to share without subscriptions',
        (tester) async {
          await pumpApp(
            tester,
            app: screenAlone(const SubscriptionsScreen()),
          );
          await tapText(tester, 'Choose podcasts');
          expect(
            find.text('No subscriptions to share.'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'a pasted message: adds the podcasts chosen, not the others',
        (
          tester,
        ) async {
          final app = await pumpApp(
            tester,
            app: screenAlone(const SubscriptionsScreen()),
          );
          await app.subscriptions.subscribe(dartPodcast);
          clipboard = 'Look: ${writeShareLink([dartPodcast, nova, paid])} Bye.';
          await tapText(tester, 'Paste the link');

          expect(
            find.text('Already in your library'),
            findsOneWidget,
          );
          expect(
            find.widgetWithText(CheckboxListTile, 'Dart Weekly'),
            findsNothing,
          );
          expect(
            find.text('nova.example'),
            findsOneWidget,
          );
          expect(app.subscriptions.podcasts, hasLength(1));

          await tester.tap(find.widgetWithText(CheckboxListTile, 'Paid').first);
          await tester.pumpAndSettle();
          await tapText(tester, 'Add 1 podcast');

          expect(
            find.byType(SharedPodcastsScreen),
            findsNothing,
          );
          expect(
            find.text('1 podcast added.'),
            findsOneWidget,
          );
          expect(
            app.subscriptions.isSubscribed(nova.feedUrl),
            isTrue,
          );
          expect(
            app.subscriptions.isSubscribed(paid.feedUrl),
            isFalse,
          );
        },
      );

      testWidgets(
        'a link with only podcasts of the library: nothing to add',
        (
          tester,
        ) async {
          final app = await pumpApp(
            tester,
            app: screenAlone(const SubscriptionsScreen()),
          );
          await app.subscriptions.subscribe(dartPodcast);
          clipboard = writeShareLink([dartPodcast]);
          await tapText(tester, 'Paste the link');

          expect(
            find.text('You already have all the podcasts of this link.'),
            findsOneWidget,
          );
          await tapText(tester, 'Add');
          expect(
            find.byType(SharedPodcastsScreen),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'tells why the clipboard gives nothing',
        (tester) async {
          await pumpApp(
            tester,
            app: screenAlone(const SubscriptionsScreen()),
          );
          await tapText(tester, 'Paste the link');
          expect(
            find.textContaining('No link of Podkast'),
            findsOneWidget,
          );

          clipboard = 'podkast://import/1/abc';
          await tester.pump(const Duration(seconds: 10));
          await tester.pumpAndSettle();
          await tapText(tester, 'Paste the link');
          expect(
            find.textContaining('This link is damaged'),
            findsOneWidget,
          );
        },
      );
    },
  );
}
