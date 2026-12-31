/// Exporting and importing the subscriptions, from the settings.
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/library/opml.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';
import 'package:shared_testing/real_time.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory download;
  setUp(() => download = Directory.systemTemp.createTempSync('podkast_dl_'));
  tearDown(() => download.deleteSync(recursive: true));

  Future<void> openTransfer(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import and export subscriptions'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'export writes the subscriptions into Download',
    (tester) async {
      await pumpApp(
        tester,
        exportFolder: () async => download,
      );
      await openDartWeekly(tester); // Subscribes.
      await tester.pageBack();
      await tester.pumpAndSettle();

      await openTransfer(tester);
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
        exportFolder: () async => download,
      );
      await openDartWeekly(tester); // Subscribes.
      await tester.pageBack();
      await tester.pumpAndSettle();

      await openTransfer(tester);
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
        exportFolder: () async => download,
      );
      await openTransfer(tester);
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
        pickTextFile: () async => Ok(opml),
      );

      await openTransfer(tester);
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
        pickTextFile: () async => const Ok('<rss/>'),
      );
      await openTransfer(tester);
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
        pickTextFile: () async => const Ok(null),
      );
      await openTransfer(tester);
      await tester.tap(find.text('Choose a file'));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(app.subscriptions.podcasts, isEmpty);
    },
  );
}
