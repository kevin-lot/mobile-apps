/// A full copy of Podkast's data in one file, to restore it on this phone or
/// on another one: see [Backups] and [applyPendingRestore].
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:shared_storage/settings.dart';
import 'package:sqlite3/sqlite3.dart';

import '../db/database.dart';
import '../local/folder_preference.dart';
import 'export_name.dart';

/// The version of the file layout. A change that an older app cannot read
/// increases it.
const backupFormat = 1;

const _damaged = BackupException('This backup is damaged.');

/// The file of [AppDatabase.open], in the app's support folder.
const _databaseName = 'podkast.sqlite';

/// The schema of the first Podkast with backups: an older file is no backup.
const _firstSchema = 10;

const _metaTable = 'podkast_backup';
const _notBackup = BackupException('Not a Podkast backup.');
const _partName = 'backup.part.sqlite';
const _pendingName = 'restore-pending.sqlite';

/// EPERM, EACCES and EEXIST: the name belongs to a file that the app cannot
/// see or replace.
const _refusedName = {1, 13, 17};

/// A file that this version of Podkast cannot restore. [message] is for the
/// user.
class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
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
  final String _supportFolder;

  /// Whether an export runs or waits.
  bool get exporting => _running > 0;

  /// Throws a [BackupException] when this version cannot restore the backup
  /// at [path]. In an isolate: the check reads the whole file.
  Future<void> check(String path) {
    final schemaVersion = _db.schemaVersion;
    return Isolate.run(() => _check(path, schemaVersion));
  }

  /// Writes `podkast-backup-<yyyy-mm-dd>.sqlite` in [folder]: the database
  /// and the small choices. The Podcast Index key stays out: it is a secret.
  Future<File> export(String folder, {DateTime? now}) {
    _running++;
    final done = _last
        .then((_) => _export(folder, now ?? DateTime.now()))
        .whenComplete(() => _running--);
    _last = done.then<void>((_) {}, onError: (_) {});
    return done;
  }

  /// Checks the backup at [path], then copies it for [applyPendingRestore].
  Future<void> stageRestore(String path) async {
    await check(path);
    final pending = '$_supportFolder/$_pendingName';
    // A copy cut short must not look like a backup at the next start.
    final part = await File(path).copy('$pending.part');
    await part.rename(pending);
  }

  Future<File> _export(String folder, DateTime now) async {
    // Built in the app's folder: Download never gets a half-written file.
    final part = File('$_supportFolder/$_partName');
    try {
      // VACUUM INTO refuses a file that exists.
      if (await part.exists()) await part.delete();
      await _db.customStatement('VACUUM INTO ?', [part.path]);
      _addMeta(part.path, await _settings.getAll());
      await Directory(folder).create(recursive: true);
      return await _copyToFreeName(part, folder, now);
    } finally {
      if (await part.exists()) await part.delete();
    }
  }
}

/// Puts a staged backup in place of the database and the choices. Call it
/// before the database opens. Returns whether it restored a backup.
Future<bool> applyPendingRestore(
  String supportFolder,
  Settings settings,
) async {
  final pending = File('$supportFolder/$_pendingName');
  if (!await pending.exists()) return false;
  final Map<String, Object?> preferences;
  try {
    final copy = sqlite3.open(pending.path);
    try {
      preferences = _readPreferences(copy);
      copy.execute('DROP TABLE $_metaTable');
    } finally {
      copy.close();
    }
    for (final suffix in const ['-journal', '-shm', '-wal']) {
      final side = File('$supportFolder/$_databaseName$suffix');
      if (await side.exists()) await side.delete();
    }
    await pending.rename('$supportFolder/$_databaseName');
  } on Object catch (e) {
    // A bad file must not stop every start: the data stays as it was.
    debugPrint('Restore failed: $e');
    if (await pending.exists()) await pending.delete();
    return false;
  }
  try {
    final current = await settings.getAll();
    await settings.replaceAll(_withLocalFolder(preferences, current));
  } on Object catch (e) {
    // The data is back: only some small choices are lost.
    debugPrint('Restore: the data is back, but not the choices: $e');
  }
  return true;
}

void _addMeta(String path, Map<String, Object?> preferences) {
  // A missing file must fail, not become an empty backup.
  final copy = sqlite3.open(path, mode: OpenMode.readWrite);
  try {
    copy.execute(
      'CREATE TABLE $_metaTable (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    copy.prepare('INSERT INTO $_metaTable (key, value) VALUES (?, ?)')
      ..execute(['format', '$backupFormat'])
      ..execute(['preferences', jsonEncode(preferences)])
      ..close();
  } finally {
    copy.close();
  }
}

void _check(String path, int schemaVersion) {
  final Database copy;
  try {
    copy = sqlite3.open(path, mode: OpenMode.readOnly);
  } on SqliteException {
    throw _notBackup;
  }
  try {
    final format = int.tryParse(_readMeta(copy, 'format') ?? '');
    if (format == null || copy.userVersion < _firstSchema) throw _notBackup;
    if (format > backupFormat || copy.userVersion > schemaVersion) {
      throw const BackupException(
        'This backup comes from a newer Podkast. Update the app first.',
      );
    }
    if (copy.select('PRAGMA quick_check').first.values.first != 'ok') {
      throw _damaged;
    }
    // Podkast has none: they would run inside the app after the restore.
    final foreign = copy.select(
      "SELECT 1 FROM sqlite_master WHERE type IN ('trigger', 'view')",
    );
    if (foreign.isNotEmpty) throw _notBackup;
    _readPreferences(copy);
  } on SqliteException {
    throw _damaged;
  } finally {
    copy.close();
  }
}

/// Scoped storage hides the files of a previous install, and refuses to
/// replace them. So a name that fails gives way to the next one.
Future<File> _copyToFreeName(File part, String folder, DateTime at) async {
  final name = exportName('backup', 'sqlite', at);
  FileSystemException? last;
  for (var n = 1; n <= 20; n++) {
    final suffix = n == 1 ? '' : '-$n';
    final target = File(
      '$folder/${name.replaceFirst('.sqlite', '$suffix.sqlite')}',
    );
    if (await target.exists()) continue;
    try {
      return await part.copy(target.path);
    } on FileSystemException catch (e) {
      // A copy that stops on a full disk leaves part of the file.
      await _deleteQuietly(target);
      if (!_refusedName.contains(e.osError?.errorCode)) rethrow;
      last = e;
    }
  }
  throw last ?? FileSystemException('No free name for the backup', folder);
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

bool _isPreference(Object? value) => switch (value) {
  bool() || num() || String() => true,
  List<Object?>() => value.every((item) => item is String),
  _ => false,
};

/// The value of [key] in the table of a backup. Null when the file is not
/// a backup.
String? _readMeta(Database copy, String key) {
  try {
    final rows = copy.select('SELECT value FROM $_metaTable WHERE key = ?', [
      key,
    ]);
    if (rows.isEmpty) return null;
    final value = rows.first['value'];
    return value is String ? value : null;
  } on SqliteException {
    return null;
  }
}

/// Throws a [BackupException] when the choices are not the types that
/// `shared_preferences` keeps.
Map<String, Object?> _readPreferences(Database copy) {
  final text = _readMeta(copy, 'preferences');
  if (text == null) return const {};
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    throw _damaged;
  }
  if (decoded is! Map<String, Object?>) throw _damaged;
  if (!decoded.values.every(_isPreference)) throw _damaged;
  return decoded;
}

/// A missing folder of another device gives way to this one.
Map<String, Object?> _withLocalFolder(
  Map<String, Object?> restored,
  Map<String, Object?> current,
) {
  final folder = restored[localFolderKey];
  if (folder is! String || Directory(folder).existsSync()) return restored;
  return {
    for (final MapEntry(:key, :value) in restored.entries)
      if (key != localFolderKey) key: value,
    localFolderKey: ?current[localFolderKey],
  };
}
