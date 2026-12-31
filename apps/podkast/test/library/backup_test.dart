import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/backup.dart';
import 'package:podkast/src/library/subscriptions.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';
import 'package:shared_storage/settings.dart';
import 'package:sqlite3/sqlite3.dart';

import '../support/fake_storage.dart';
import '../support/fixtures.dart';

/// Writing the choices fails: a full disk, for example.
class _FailingSettings extends MemorySettings {
  @override
  Future<void> replaceAll(Map<SettingKey, Object?> values) {
    return Future.error(PlatformException(code: 'full'));
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late Directory folder;
  late MemorySettings settings;
  late String support;

  setUp(() async {
    db = memoryDatabase();
    folder = Directory.systemTemp.createTempSync('podkast_backup_');
    settings = MemorySettings();
    support = '${folder.path}/support';
    Directory(support).createSync();
    await SubscriptionStore(db).subscribe(dartPodcast);
    await settings.setBool(
      const SettingKey('episodes.hidePlayed'),
      true,
    );
  });

  tearDown(() async {
    await db.close();
    folder.deleteSync(recursive: true);
  });

  Backups backupsOf(AppDatabase db) {
    return Backups(
      db: db,
      settings: settings,
      supportFolder: Directory(support),
    );
  }

  Future<Result<File, BackupFailure>> tryExport() {
    return backupsOf(db).export(
      Directory('${folder.path}/Download'),
      now: DateTime(2026, 12, 6),
    );
  }

  Future<File> export() async {
    return valueOf(await tryExport());
  }

  test(
    'export writes the database with the choices',
    () async {
      final file = await export();

      expect(
        file.path,
        endsWith('/podkast-backup-2026-12-06.sqlite'),
      );
      final copy = sqlite3.open(file.path);
      addTearDown(copy.close);
      expect(
        copy.select('SELECT * FROM subscriptions'),
        hasLength(1),
      );
      expect(
        copy.select("SELECT value FROM podkast_backup WHERE key = 'format'"),
        [
          {'value': '$backupFormat'},
        ],
      );
    },
  );

  test(
    'a second export on the same day takes the next name',
    () async {
      final first = await export();
      final second = await export();
      expect(
        first.path,
        endsWith('/podkast-backup-2026-12-06.sqlite'),
      );
      expect(
        second.path,
        endsWith('/podkast-backup-2026-12-06-2.sqlite'),
      );
    },
  );

  test(
    'two exports at once both keep the data',
    () async {
      final backups = backupsOf(db);
      final files = await Future.wait([
        backups.export(Directory('${folder.path}/Download')),
        backups.export(Directory('${folder.path}/Download')),
      ]);
      for (final file in files) {
        final copy = sqlite3.open(valueOf(file).path);
        addTearDown(copy.close);
        expect(
          copy.select('SELECT * FROM subscriptions'),
          hasLength(1),
        );
      }
    },
  );

  test(
    'a copy that fails for another reason stops at once',
    () async {
      // A folder in place of the file: the copy fails, but not on the name.
      Directory('${folder.path}/Download/podkast-backup-2026-12-06.sqlite').createSync(recursive: true);
      expect(
        failureOf(await tryExport()),
        isA<BackupNotWritten>(),
      );
      expect(
        Directory('${folder.path}/Download').listSync(),
        hasLength(1),
      );
    },
  );

  test(
    'every name refused: a failure, and no file stays',
    () async {
      final download = Directory('${folder.path}/Download')..createSync();
      // Read only: each name is refused, and no file stays.
      Process.runSync('chmod', ['a-w', download.path]);
      addTearDown(() => Process.runSync('chmod', ['u+w', download.path]));
      expect(
        failureOf(await tryExport()),
        isA<BackupNotWritten>(),
      );
      expect(download.listSync(), isEmpty);
    },
  );

  test(
    'export leaves no file in the app folder',
    () async {
      await export();
      expect(Directory(support).listSync(), isEmpty);
    },
  );

  test(
    'a restore at the next start brings back the data',
    () async {
      final file = await export();
      valueOf(await backupsOf(db).stageRestore(File(file.path)));
      final restored = MemorySettings();
      await restored.setString(const SettingKey('other'), 'gone');

      expect(
        await applyPendingRestore(Directory(support), restored),
        isTrue,
      );

      expect(
        await restored.getAll(),
        {
          const SettingKey('episodes.hidePlayed'): true,
        },
      );
      expect(
        File('$support/restore-pending.sqlite').existsSync(),
        isFalse,
      );
      final reopened = AppDatabase(
        NativeDatabase(
          File('$support/podkast.sqlite'),
        ),
      );
      addTearDown(reopened.close);
      final subscriptions = SubscriptionStore(reopened);
      await subscriptions.load();
      expect(
        subscriptions.isSubscribed(dartPodcast.feedUrl),
        isTrue,
      );
      final tables = await reopened.customSelect("SELECT name FROM sqlite_master WHERE name = 'podkast_backup'").get();
      expect(tables, isEmpty);
    },
  );

  test(
    'the data comes back even when the choices fail',
    () async {
      final file = await export();
      valueOf(await backupsOf(db).stageRestore(File(file.path)));

      expect(
        await applyPendingRestore(Directory(support), _FailingSettings()),
        isTrue,
      );

      expect(
        File('$support/podkast.sqlite').existsSync(),
        isTrue,
      );
    },
  );

  group(
    'the podcasts folder',
    () {
      Future<Map<SettingKey, Object?>> restoreWith(String backupFolder) async {
        await settings.setString(
          const SettingKey('local.folder'),
          backupFolder,
        );
        final file = await export();
        valueOf(await backupsOf(db).stageRestore(File(file.path)));
        final here = MemorySettings();
        await here.setString(
          const SettingKey('local.folder'),
          '/here',
        );
        await applyPendingRestore(Directory(support), here);
        return here.getAll();
      }

      test(
        'of the backup, when it exists here',
        () async {
          final choices = await restoreWith(folder.path);
          expect(
            choices[const SettingKey('local.folder')],
            folder.path,
          );
          expect(
            choices[const SettingKey('episodes.hidePlayed')],
            isTrue,
          );
        },
      );

      test(
        'of this device, when the backup\'s is missing',
        () async {
          final choices = await restoreWith('/no/such/folder');
          expect(
            choices[const SettingKey('local.folder')],
            '/here',
          );
          expect(
            choices[const SettingKey('episodes.hidePlayed')],
            isTrue,
          );
        },
      );
    },
  );

  test(
    'without a staged backup, the start changes nothing',
    () async {
      expect(
        await applyPendingRestore(Directory(support), settings),
        isFalse,
      );
      expect(
        await settings.getAll(),
        {
          const SettingKey('episodes.hidePlayed'): true,
        },
      );
    },
  );

  test(
    'staged choices of a wrong type are dropped at the start',
    () async {
      final file = await export();
      _setPreferences(json: '[]', path: file.path);
      await File(file.path).copy('$support/restore-pending.sqlite');

      expect(
        await applyPendingRestore(Directory(support), settings),
        isFalse,
      );

      expect(
        File('$support/restore-pending.sqlite').existsSync(),
        isFalse,
      );
      expect(
        File('$support/podkast.sqlite').existsSync(),
        isFalse,
      );
    },
  );

  test(
    'a bad staged file is dropped, and the data stays',
    () async {
      File('$support/restore-pending.sqlite').writeAsStringSync('not sqlite');
      File('$support/podkast.sqlite').writeAsStringSync('current');

      expect(
        await applyPendingRestore(Directory(support), settings),
        isFalse,
      );

      expect(
        File('$support/restore-pending.sqlite').existsSync(),
        isFalse,
      );
      expect(
        File('$support/podkast.sqlite').readAsStringSync(),
        'current',
      );
      expect(
        await settings.getAll(),
        {
          const SettingKey('episodes.hidePlayed'): true,
        },
      );
    },
  );

  test(
    'a staged text that is not UTF-8 is dropped at the start',
    () async {
      final file = await export();
      _breakPreferences(file.path);
      await File(file.path).copy('$support/restore-pending.sqlite');

      expect(
        await applyPendingRestore(Directory(support), settings),
        isFalse,
      );

      expect(
        File('$support/restore-pending.sqlite').existsSync(),
        isFalse,
      );
    },
  );

  group(
    'check',
    () {
      test(
        'accepts a backup of an older schema',
        () async {
          final file = await export();
          final copy = sqlite3.open(file.path)..userVersion = 10;
          copy.close();
          valueOf(await backupsOf(db).check(File(file.path)));
        },
      );

      test(
        'refuses a schema older than the first backup',
        () async {
          final file = await export();
          final copy = sqlite3.open(file.path)..userVersion = 9;
          copy.close();
          expect(
            failureOf(await backupsOf(db).check(File(file.path))),
            isA<NotBackup>(),
          );
        },
      );

      test(
        'refuses a file that is not a database',
        () async {
          final file = File('${folder.path}/notes.txt')..writeAsStringSync('hi');
          expect(
            failureOf(await backupsOf(db).check(File(file.path))),
            isA<NotBackup>(),
          );
        },
      );

      test(
        'refuses a database that is not a backup',
        () async {
          final path = '${folder.path}/other.sqlite';
          sqlite3.open(path)
            ..execute('CREATE TABLE t (x)')
            ..close();
          expect(
            failureOf(await backupsOf(db).check(File(path))),
            isA<NotBackup>(),
          );
        },
      );

      test(
        'refuses a backup of a newer schema',
        () async {
          final file = await export();
          final copy = sqlite3.open(file.path)..userVersion = db.schemaVersion + 1;
          copy.close();
          expect(
            failureOf(await backupsOf(db).check(File(file.path))),
            isA<BackupTooNew>(),
          );
        },
      );

      test(
        'refuses a backup with a trigger',
        () async {
          final file = await export();
          sqlite3.open(file.path)
            ..execute(
              'CREATE TRIGGER wipe AFTER INSERT ON subscriptions '
              'BEGIN DELETE FROM subscriptions; END',
            )
            ..close();
          expect(
            failureOf(await backupsOf(db).check(File(file.path))),
            isA<NotBackup>(),
          );
        },
      );

      test(
        'refuses a backup of a newer format',
        () async {
          final file = await export();
          sqlite3.open(file.path)
            ..execute(
              "UPDATE podkast_backup SET value = '${backupFormat + 1}' "
              "WHERE key = 'format'",
            )
            ..close();
          expect(
            failureOf(await backupsOf(db).check(File(file.path))),
            isA<BackupTooNew>(),
          );
        },
      );

      for (final (name, preferences) in [
        ('not JSON', '{'),
        ('not an object', '[]'),
        ('a list of numbers', '{"list": [1]}'),
        ('a nested object', '{"map": {}}'),
      ]) {
        test(
          'refuses choices that are $name',
          () async {
            final file = await export();
            _setPreferences(json: preferences, path: file.path);
            expect(
              failureOf(await backupsOf(db).check(File(file.path))),
              isA<BackupDamaged>(),
            );
          },
        );
      }

      test(
        'refuses a text that is not UTF-8',
        () async {
          final file = await export();
          _breakPreferences(file.path);
          expect(
            failureOf(await backupsOf(db).check(File(file.path))),
            isA<BackupDamaged>(),
          );
        },
      );

      test(
        'refuses a damaged database',
        () async {
          for (var i = 0; i < 200; i++) {
            await SubscriptionStore(db).subscribe(
              Podcast(
                feedUrl: FeedUrl(Uri.parse('https://e.com/$i')),
                title: 'Show $i',
              ),
            );
          }
          final file = await export();
          final bytes = file.readAsBytesSync();
          // Page 2 belongs to a table of the app, not to the table of the backup.
          final pageSize = bytes[16] << 8 | bytes[17];
          bytes.fillRange(pageSize, pageSize * 2, 0x55);
          file.writeAsBytesSync(bytes);
          expect(
            failureOf(await backupsOf(db).check(File(file.path))),
            isA<BackupDamaged>(),
          );
        },
      );

      test(
        'a refused file is not staged',
        () async {
          final file = File('${folder.path}/notes.txt')..writeAsStringSync('hi');
          expect(
            failureOf(await backupsOf(db).stageRestore(File(file.path))),
            isA<NotBackup>(),
          );
          expect(
            File('$support/restore-pending.sqlite').existsSync(),
            isFalse,
          );
        },
      );
    },
  );
}

void _breakPreferences(String path) {
  sqlite3.open(path)
    ..execute(
      "UPDATE podkast_backup SET value = CAST(x'FF' AS TEXT) "
      "WHERE key = 'preferences'",
    )
    ..close();
}

void _setPreferences({
  required String json,
  required String path,
}) {
  sqlite3.open(path)
    ..execute(
      "UPDATE podkast_backup SET value = ? WHERE key = 'preferences'",
      [json],
    )
    ..close();
}
