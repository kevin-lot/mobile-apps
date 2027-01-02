/// Backing up and restoring all the data, on their page.
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/backup_screen.dart';
import 'package:podkast/src/ui/settings_screen.dart';
import 'package:shared_testing/support/real_time_tester.dart';
import 'package:shared_testing/support/test_folder.dart';

import '../support/app_harness.dart';
import '../support/screen_alone.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory download;
  setUp(() => download = testFolder());

  Future<String> backUp(WidgetTester tester) async {
    await tester.tap(find.text('Back up now'));
    final saved = find.textContaining('Backed up to');
    await tester.waitFor(saved);
    expect(saved, findsOneWidget);
    return download.listSync().single.path;
  }

  testWidgets(
    'the page tells what a backup has and does not have',
    (
      tester,
    ) async {
      await pumpApp(
        tester,
        app: screenAlone(const BackupScreen()),
      );

      expect(
        find.text('Subscriptions, progress, queue and settings'),
        findsOneWidget,
      );
      expect(
        find.text('Not the audio files or the key'),
        findsOneWidget,
      );
      expect(
        find.textContaining('replaces all the data'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'back up writes one file into Download',
    (tester) async {
      await pumpApp(
        tester,
        app: screenAlone(const BackupScreen()),
        exportFolder: () async => download,
      );
      final path = await backUp(tester);
      expect(path, endsWith('.sqlite'));
    },
  );

  testWidgets(
    'back up names the folder and the file',
    (tester) async {
      await pumpApp(
        tester,
        app: screenAlone(const BackupScreen()),
        exportFolder: () async => download,
      );
      final path = await backUp(tester);
      final folder = download.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      final name = File(path).uri.pathSegments.last;
      expect(
        find.text('Backed up to $folder/$name.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'back up says it runs, and ignores a second tap',
    (tester) async {
      await pumpApp(
        tester,
        app: screenAlone(const BackupScreen()),
        exportFolder: () async => download,
      );

      await tester.tap(find.text('Back up now'));
      await tester.pump();
      expect(find.text('Backing up…'), findsOneWidget);
      await tester.tap(find.text('Back up now'));
      final saved = find.textContaining('Backed up to');
      await tester.waitFor(saved);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));

      expect(saved, findsOneWidget);
      expect(download.listSync(), hasLength(1));
    },
  );

  testWidgets(
    'restore asks, then stops the player and closes',
    (tester) async {
      late String path;
      var exited = false;
      final app = await pumpApp(
        tester,
        app: screenAlone(const BackupScreen()),
        exitApp: () async => exited = true,
        exportFolder: () async => download,
        pickFile: () async => File(path),
      );
      path = await backUp(tester);

      await tester.tap(find.text('Choose a backup'));
      await tester.waitFor(find.text('Restore this backup?'));
      expect(
        find.text('Restore this backup?'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
      final pending = File('${app.supportFolder}/restore-pending.sqlite');
      await tester.waitUntil('the app closes', () => exited);

      expect(exited, isTrue);
      expect(app.playback.calls, contains('stop'));
      expect(pending.existsSync(), isTrue);
    },
  );

  testWidgets(
    'restore closes the app after the user leaves the page',
    (
      tester,
    ) async {
      late String path;
      var exited = false;
      await pumpApp(
        tester,
        app: screenAlone(const SettingsScreen()),
        exitApp: () async => exited = true,
        exportFolder: () async => download,
        pickFile: () async => File(path),
      );
      await tester.tap(find.text('Backup and restore'));
      await tester.pumpAndSettle();
      path = await backUp(tester);
      await tester.tap(find.text('Choose a backup'));
      await tester.waitFor(find.text('Restore this backup?'));

      await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
      // The copy runs in real time: the page goes before its end.
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(BackupScreen), findsNothing);
      expect(exited, isFalse);
      await tester.waitUntil('the app closes', () => exited);

      expect(exited, isTrue);
    },
  );

  testWidgets(
    'restore cancelled: nothing waits for the next start',
    (
      tester,
    ) async {
      late String path;
      final app = await pumpApp(
        tester,
        app: screenAlone(const BackupScreen()),
        exportFolder: () async => download,
        pickFile: () async => File(path),
      );
      path = await backUp(tester);

      await tester.tap(find.text('Choose a backup'));
      await tester.waitFor(find.text('Cancel'));
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(
        File('${app.supportFolder}/restore-pending.sqlite').existsSync(),
        isFalse,
      );
    },
  );

  testWidgets(
    'restore of another file: says so, and asks nothing',
    (
      tester,
    ) async {
      final notes = File('${download.path}/notes.txt')..writeAsStringSync('hi');
      await pumpApp(
        tester,
        app: screenAlone(const BackupScreen()),
        pickFile: () async => notes,
      );

      await tester.tap(find.text('Choose a backup'));
      await tester.waitFor(find.text('Not a Podkast backup.'));

      expect(
        find.text('Not a Podkast backup.'),
        findsOneWidget,
      );
      expect(
        find.text('Restore this backup?'),
        findsNothing,
      );
    },
  );
}
