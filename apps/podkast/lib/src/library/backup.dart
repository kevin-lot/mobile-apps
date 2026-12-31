/// A full copy of Podkast's data in one file, to restore it on this phone or
/// on another one: see [Backups] and [applyPendingRestore].
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_result/result.dart';
import 'package:shared_storage/settings.dart';
import 'package:sqlite3/sqlite3.dart';

import '../db/database.dart';
import '../local/folder_preference.dart';
import 'export_name.dart';

/// The version of the file layout. A change that an older app cannot read
/// increases it.
const backupFormat = 1;

/// The file of [AppDatabase.open], in the app's support folder.
const _databaseName = 'podkast.sqlite';

/// The schema of the first Podkast with backups: an older file is no backup.
const _firstSchema = 10;

const _metaTable = 'podkast_backup';
const _partName = 'backup.part.sqlite';
const _pendingName = 'restore-pending.sqlite';

/// EPERM, EACCES and EEXIST: the name belongs to a file that the app cannot
/// see or replace.
const _refusedName = {1, 13, 17};

/// Why a backup is not written, or not restored.
sealed class BackupFailure implements Failure {
  const BackupFailure();

  @override
  String toString() {
    return message;
  }
}

/// The backup is damaged.
final class BackupDamaged extends BackupFailure {
  const BackupDamaged();

  @override
  String get message {
    return 'Damaged';
  }
}

/// The backup is not in the folder of the export.
final class BackupNotWritten extends BackupFailure {
  const BackupNotWritten(this.cause);

  final String cause;

  @override
  String get message {
    return cause;
  }
}

/// The backup comes from a newer Podkast.
final class BackupTooNew extends BackupFailure {
  const BackupTooNew();

  @override
  String get message {
    return 'From a newer version';
  }
}

/// The data of the backup is not in place of the one of the app.
final class DataNotRestored extends BackupFailure {
  const DataNotRestored(this.cause);

  final String cause;

  @override
  String get message {
    return cause;
  }
}

/// The file is no backup of Podkast.
final class NotBackup extends BackupFailure {
  const NotBackup();

  @override
  String get message {
    return 'Not a backup';
  }
}

/// Writes backups, and gets a backup ready for the next start.
class Backups {
  Backups({
    required this._db,
    required this._settings,
    required this._supportFolder,
  });

  /// The end of the last export: exports share one temp file, so they wait.
  Future<void> _last = Future.value();

  /// The exports that run or wait.
  int _running = 0;

  final AppDatabase _db;
  final Settings _settings;
  final Directory _supportFolder;

  /// Whether an export runs or waits.
  bool get exporting {
    return _running > 0;
  }

  /// Whether this version can restore the backup [file]. In an isolate: the
  /// check reads the whole file.
  Future<Result<void, BackupFailure>> check(File file) {
    final schemaVersion = _db.schemaVersion;
    return Isolate.run(() => _check(file, schemaVersion));
  }

  /// Writes `podkast-backup-<yyyy-mm-dd>.sqlite` in [folder]: the database
  /// and the small choices. The Podcast Index key stays out: it is a secret.
  Future<Result<File, BackupFailure>> export(
    Directory folder, {
    DateTime? now,
  }) async {
    _running++;
    final before = _last;
    final end = Completer<void>();
    _last = end.future;
    try {
      await before;
      return await _export(folder, now ?? DateTime.now());
    } finally {
      _running--;
      end.complete();
    }
  }

  /// Checks the backup [file], then copies it for [applyPendingRestore].
  Future<Result<void, BackupFailure>> stageRestore(File file) async {
    if (await check(file) case Err(:final failure)) return Err(failure);
    final pending = '${_supportFolder.path}/$_pendingName';
    try {
      // A copy cut short must not look like a backup at the next start.
      final part = await file.copy('$pending.part');
      await part.rename(pending);
      return const Ok(null);
    } on FileSystemException catch (e) {
      return Err(DataNotRestored('$e'));
    }
  }

  Future<Result<File, BackupFailure>> _export(
    Directory folder,
    DateTime now,
  ) async {
    // Built in the app's folder: Download never gets a half-written file.
    final part = File('${_supportFolder.path}/$_partName');
    try {
      // VACUUM INTO refuses a file that exists.
      if (await part.exists()) await part.delete();
      await _db.customStatement('VACUUM INTO ?', [part.path]);
      _addMeta(part, await _settings.getAll());
      await folder.create(recursive: true);
      return await _copyToFreeName(part, folder, now);
    } on DriftRemoteException catch (e) {
      // The database is in another isolate, except in the tests.
      return Err(BackupNotWritten('${e.remoteCause}'));
    } on FileSystemException catch (e) {
      return Err(BackupNotWritten('$e'));
    } on PlatformException catch (e) {
      return Err(BackupNotWritten('$e'));
    } on SqliteException catch (e) {
      return Err(BackupNotWritten('$e'));
    } finally {
      if (await part.exists()) await part.delete();
    }
  }
}

/// Puts a staged backup in place of the database and the choices. Call it
/// before the database opens. Returns whether it restored a backup.
Future<bool> applyPendingRestore(
  Directory supportFolder,
  Settings settings,
) async {
  final pending = File('${supportFolder.path}/$_pendingName');
  if (!await pending.exists()) return false;
  switch (await _putBack(pending, supportFolder)) {
    case Err(:final failure):
      debugPrint('Restore failed: $failure');
      return false;
    case Ok(value: final preferences):
      try {
        final current = await settings.getAll();
        await settings.replaceAll(
          _withLocalFolder(
            current: current,
            restored: preferences,
          ),
        );
      } on PlatformException catch (e) {
        // The data is back: only some small choices are lost.
        debugPrint('Restore: the data is back, but not the choices: $e');
      }
      return true;
  }
}

void _addMeta(
  File file,
  Map<SettingKey, Object?> preferences,
) {
  // A missing file must fail, not become an empty backup.
  final copy = sqlite3.open(file.path, mode: OpenMode.readWrite);
  try {
    copy.execute('CREATE TABLE $_metaTable (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
    copy.prepare('INSERT INTO $_metaTable (key, value) VALUES (?, ?)')
      ..execute(['format', '$backupFormat'])
      ..execute(['preferences', jsonEncode(preferences)])
      ..close();
  } finally {
    copy.close();
  }
}

Result<void, BackupFailure> _check(
  File file,
  int schemaVersion,
) {
  final Database copy;
  try {
    copy = sqlite3.open(file.path, mode: OpenMode.readOnly);
  } on SqliteException {
    return const Err(NotBackup());
  }
  try {
    final format = int.tryParse(_readMeta(copy, 'format') ?? '');
    if (format == null || copy.userVersion < _firstSchema) {
      return const Err(NotBackup());
    }
    if (format > backupFormat || copy.userVersion > schemaVersion) {
      return const Err(BackupTooNew());
    }
    if (copy.select('PRAGMA quick_check').first.values.first != 'ok') {
      return const Err(BackupDamaged());
    }
    // Podkast has none: they would run inside the app after the restore.
    final foreign = copy.select("SELECT 1 FROM sqlite_master WHERE type IN ('trigger', 'view')");
    if (foreign.isNotEmpty) return const Err(NotBackup());
    return _readPreferences(copy);
  } on FormatException {
    // A text that is not UTF-8: SQLite does not check it.
    return const Err(BackupDamaged());
  } on SqliteException {
    return const Err(BackupDamaged());
  } finally {
    copy.close();
  }
}

/// Scoped storage hides the files of a previous install, and refuses to
/// replace them. So a name that fails gives way to the next one.
Future<Result<File, BackupFailure>> _copyToFreeName(
  File part,
  Directory folder,
  DateTime at,
) async {
  final name = exportName(
    at: at,
    extension: 'sqlite',
    kind: 'backup',
  );
  FileSystemException? last;
  for (var n = 1; n <= 20; n++) {
    final suffix = n == 1 ? '' : '-$n';
    final target = File('${folder.path}/${name.replaceFirst('.sqlite', '$suffix.sqlite')}');
    if (await target.exists()) continue;
    try {
      return Ok(await part.copy(target.path));
    } on FileSystemException catch (e) {
      // A copy that stops on a full disk leaves part of the file.
      await _deleteQuietly(target);
      if (!_refusedName.contains(e.osError?.errorCode)) {
        return Err(BackupNotWritten('$e'));
      }
      last = e;
    }
  }
  return Err(
    BackupNotWritten(
      '${last ?? 'No free name in ${folder.path}'}',
    ),
  );
}

/// The file may belong to another install: then the delete fails, and that
/// is right.
Future<void> _deleteQuietly(File file) async {
  try {
    if (await file.exists()) await file.delete();
  } on FileSystemException catch (e) {
    debugPrint('Backup: cannot delete ${file.path}: $e');
  }
}

bool _isPreference(Object? value) {
  return switch (value) {
    bool() || num() || String() => true,
    List<Object?>() => value.every((item) => item is String),
    _ => false,
  };
}

/// Puts the database of the backup [pending] in place of the one of the app.
/// Gives the choices of the backup.
Future<Result<Map<SettingKey, Object?>, BackupFailure>> _putBack(
  File pending,
  Directory supportFolder,
) async {
  try {
    final copy = sqlite3.open(pending.path);
    final Result<Map<SettingKey, Object?>, BackupFailure> preferences;
    try {
      preferences = _readPreferences(copy);
      copy.execute('DROP TABLE $_metaTable');
    } finally {
      copy.close();
    }
    if (preferences case Err()) return preferences;
    for (final suffix in const ['-journal', '-shm', '-wal']) {
      final side = File('${supportFolder.path}/$_databaseName$suffix');
      if (await side.exists()) await side.delete();
    }
    await pending.rename('${supportFolder.path}/$_databaseName');
    return preferences;
  } on FileSystemException catch (e) {
    return Err(DataNotRestored('$e'));
  } on FormatException catch (e) {
    return Err(DataNotRestored(e.message));
  } on SqliteException catch (e) {
    return Err(DataNotRestored('$e'));
  } finally {
    // A bad file must not stop every start: the data stays as it was.
    if (await pending.exists()) await pending.delete();
  }
}

/// The value of [key] in the table of a backup. Null when the file is not
/// a backup.
String? _readMeta(
  Database copy,
  String key,
) {
  try {
    final rows = copy.select(
      'SELECT value FROM $_metaTable WHERE key = ?',
      [
        key,
      ],
    );
    if (rows.isEmpty) return null;
    final value = rows.first['value'];
    return value is String ? value : null;
  } on SqliteException {
    return null;
  }
}

/// The choices, when they have the types that `shared_preferences` keeps.
Result<Map<SettingKey, Object?>, BackupFailure> _readPreferences(Database copy) {
  final text = _readMeta(copy, 'preferences');
  if (text == null) return const Ok({});
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    return const Err(BackupDamaged());
  }
  return switch (decoded) {
    final Map<String, Object?> choices when choices.values.every(_isPreference) => Ok({
      for (final MapEntry(:key, :value) in choices.entries) SettingKey(key): value,
    }),
    _ => const Err(BackupDamaged()),
  };
}

/// A missing folder of another device gives way to this one.
Map<SettingKey, Object?> _withLocalFolder({
  required Map<SettingKey, Object?> current,
  required Map<SettingKey, Object?> restored,
}) {
  final folder = restored[localFolderKey];
  if (folder is! String || Directory(folder).existsSync()) return restored;
  return {
    for (final MapEntry(:key, :value) in restored.entries)
      if (key != localFolderKey) key: value,
    localFolderKey: ?current[localFolderKey],
  };
}
