/// Backing up and restoring all the data, from the settings.
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/backup.dart';
import 'package:podkast/src/library/settings.dart';
import 'package:podkast/src/ui/settings_screen.dart';

import '../support/app_harness.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory download;
  setUp(() => download = Directory.systemTemp.createTempSync('podkast_dl_'));
  tearDown(() => download.deleteSync(recursive: true));

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    // "Backup" is under the first screen.
    await tester.scrollUntilVisible(find.text('Podcasts folder'), 200);
    await tester.pumpAndSettle();
  }

  /// File I/O only progresses in real time.
  Future<void> settleIo(WidgetTester tester, Finder until) async {
    for (var i = 0; i < 100 && until.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
  }

  Future<String> backUp(WidgetTester tester) async {
    await openSettings(tester);
    await tester.tap(find.text('Back up'));
    final saved = find.textContaining('Backed up to');
    await settleIo(tester, saved);
    expect(saved, findsOneWidget);
    return download.listSync().single.path;
  }

  testWidgets('back up writes one file into Download', (tester) async {
    await pumpApp(tester, exportFolder: () async => download.path);
    final path = await backUp(tester);
    expect(path, endsWith('.sqlite'));
  });

  testWidgets('back up names the folder and the file', (tester) async {
    await pumpApp(tester, exportFolder: () async => download.path);
    final path = await backUp(tester);
    final folder = download.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    final name = File(path).uri.pathSegments.last;
    expect(find.text('Backed up to $folder/$name.'), findsOneWidget);
  });

  testWidgets('back up says it runs, and ignores a second tap', (tester) async {
    await pumpApp(tester, exportFolder: () async => download.path);
    await openSettings(tester);

    await tester.tap(find.text('Back up'));
    await tester.pump();
    expect(find.text('Backing up…'), findsOneWidget);
    await tester.tap(find.text('Back up'));
    final saved = find.textContaining('Backed up to');
    await settleIo(tester, saved);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );

    expect(saved, findsOneWidget);
    expect(download.listSync(), hasLength(1));
  });

  testWidgets('restore asks, then stops the player and closes', (tester) async {
    late String path;
    var exited = false;
    final app = await pumpApp(
      tester,
      exitApp: () async => exited = true,
      exportFolder: () async => download.path,
      pickFile: () async => path,
    );
    path = await backUp(tester);

    await tester.tap(find.text('Restore a backup'));
    await settleIo(tester, find.text('Restore this backup?'));
    expect(find.text('Restore this backup?'), findsOneWidget);
    await tester.tap(find.text('Restore'));
    final pending = File('${app.supportFolder}/restore-pending.sqlite');
    for (var i = 0; i < 100 && !exited; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }

    expect(exited, isTrue);
    expect(app.playback.calls, contains('stop'));
    expect(pending.existsSync(), isTrue);
  });

  testWidgets('restore closes the app after the user leaves the settings', (
    tester,
  ) async {
    late String path;
    var exited = false;
    await pumpApp(
      tester,
      exitApp: () async => exited = true,
      exportFolder: () async => download.path,
      pickFile: () async => path,
    );
    path = await backUp(tester);
    await tester.tap(find.text('Restore a backup'));
    await settleIo(tester, find.text('Restore this backup?'));

    await tester.tap(find.text('Restore'));
    // The copy runs in real time: the page goes before its end.
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsNothing);
    expect(exited, isFalse);
    for (var i = 0; i < 100 && !exited; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }

    expect(exited, isTrue);
  });

  testWidgets('restore cancelled: nothing waits for the next start', (
    tester,
  ) async {
    late String path;
    final app = await pumpApp(
      tester,
      exportFolder: () async => download.path,
      pickFile: () async => path,
    );
    path = await backUp(tester);

    await tester.tap(find.text('Restore a backup'));
    await settleIo(tester, find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(
      File('${app.supportFolder}/restore-pending.sqlite').existsSync(),
      isFalse,
    );
  });

  testWidgets('restore of another file: says so, and asks nothing', (
    tester,
  ) async {
    final notes = File('${download.path}/notes.txt')..writeAsStringSync('hi');
    await pumpApp(tester, pickFile: () async => notes.path);
    await openSettings(tester);

    await tester.tap(find.text('Restore a backup'));
    await settleIo(tester, find.text('Not a Podkast backup.'));

    expect(find.text('Not a Podkast backup.'), findsOneWidget);
    expect(find.text('Restore this backup?'), findsNothing);
  });

  testWidgets('restore: any other error of the check says so', (tester) async {
    await pumpApp(
      tester,
      backups: _BrokenBackups.new,
      pickFile: () async => '/any/file',
    );
    await openSettings(tester);

    await tester.tap(find.text('Restore a backup'));
    await settleIo(tester, find.text('Can’t read this backup.'));

    expect(find.text('Can’t read this backup.'), findsOneWidget);
    expect(find.text('Restore this backup?'), findsNothing);
  });
}

/// Its check fails with an error that is not a [BackupException].
class _BrokenBackups extends Backups {
  _BrokenBackups(AppDatabase db)
    : super(db: db, settings: MemorySettings(), supportFolder: '.');

  @override
  Future<void> check(String path) => Future.error(StateError('broken'));
}
