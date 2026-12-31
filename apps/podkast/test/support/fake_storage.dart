/// An in-memory database, a disk with a set free space, and the download
/// service.
library;

import 'dart:async';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/download_keep_alive.dart';
import 'package:podkast/src/library/storage_space.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/models/paths.dart';

/// A disk with [free] bytes left (100 GB unless set); null: unknown.
class FakeStorageSpace implements StorageSpace {
  FakeStorageSpace([int? free = 100 * 1000 * 1000 * 1000]) : free = ByteSize.tryParse(free);

  ByteSize? free;

  @override
  Future<ByteSize?> freeBytes(RootFolder folder) async {
    return free;
  }
}

/// Records what the download service is told.
class RecordingKeepAlive implements DownloadKeepAlive {
  final calls = <String>[];

  @override
  Future<void> hold(int count) async {
    calls.add('hold $count');
  }

  @override
  Future<void> release() async {
    calls.add('release');
  }
}

/// An in-memory database, as the app's.
AppDatabase memoryDatabase() {
  return AppDatabase(
    // Streams closed synchronously: in widget tests, drift's close timer
    // would never fire on the fake clock, and tear-down would hang.
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}
