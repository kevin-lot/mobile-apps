/// The podcasts folder without Android: the files of the disk, and images in
/// memory.
library;

import 'dart:io';

import 'dart:typed_data';

import 'package:podkast/src/local/folder_access.dart';
import 'package:podkast/src/local/folder_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/models/versions.dart';
import 'package:shared_result/result.dart';

class FakeFolderAccess implements FolderAccess {
  FakeFolderAccess({this.granted = true});

  /// The bytes of each image, by path. New bytes are a new version.
  final images = <String, List<int>>{};

  /// What [open] was asked for, one list for each call.
  final opened = <List<AudioUrl>>[];

  /// Files that Android lists but does not open, write or delete.
  bool Function(String path) refuses = (_) => false;

  var released = 0;

  /// An access to read only, that an old version took.
  var readOnly = false;

  /// What [hasAccess] waits for.
  Future<void>? asking;

  bool granted;

  /// The folder of the access that Android keeps, when the app lost the
  /// answer of the picker.
  RootFolder? kept;

  /// What the user picks; null: they cancel.
  RootFolder? picked;

  static Uri addressOf(String path) {
    return Uri.parse('content://folder/document/${Uri.encodeComponent(path)}');
  }

  static String _parent(String path) {
    return path.substring(0, path.lastIndexOf('/'));
  }

  static String _pathOf(Uri url) {
    return Uri.decodeComponent(url.path.split('/').last);
  }

  @override
  AudioUrl audioUrlOf(
    RootFolder root,
    FilePath path,
  ) {
    return AudioUrl(addressOf(path.value));
  }

  @override
  Future<Result<void, FolderFailure>> delete(
    RootFolder root,
    FilePath path,
  ) async {
    final file = File(path.value);
    if (!file.existsSync()) return Err(FolderMissing(path.value));
    if (refuses(path.value)) {
      return const Err(
        FolderCallFailed(
          cause: 'refused',
          operation: 'delete',
        ),
      );
    }
    file.deleteSync();
    return const Ok(null);
  }

  @override
  Future<Result<List<FolderFile>, FolderFailure>> files(
    RootFolder root,
    ShowFolder folder, {
    required bool recursive,
  }) async {
    final path = folder.value;
    final directory = Directory(path);
    if (!granted || !directory.existsSync()) return Err(FolderMissing(path));
    return Ok([
      for (final entity in directory.listSync(recursive: recursive))
        if (entity is File)
          FolderFile(
            modified: entity.lastModifiedSync(),
            path: FilePath(entity.path),
            sizeInBytes: ByteSize(entity.lengthSync()),
          ),
      for (final MapEntry(key: image, value: bytes) in images.entries)
        if (recursive ? image.startsWith('$path/') : _parent(image) == path)
          FolderFile(
            modified: DateTime(2026),
            path: FilePath(image),
            sizeInBytes: ByteSize(bytes.length),
          ),
    ]);
  }

  @override
  Future<Result<RootFolder?, FolderFailure>> grantedFolder() async {
    return Ok(granted ? kept : null);
  }

  @override
  Future<Result<bool, FolderFailure>> hasAccess(RootFolder folder) async {
    await asking;
    return Ok(granted && !readOnly);
  }

  @override
  ArtworkUrl imageUrlOf(
    RootFolder root,
    FilePath path,
  ) {
    return ArtworkUrl(addressOf(path.value));
  }

  @override
  Future<Result<List<File?>, FolderFailure>> open(List<AudioUrl> urls) async {
    opened.add(urls);
    return Ok([
      for (final url in urls) refuses(_pathOf(url.value)) ? null : File(_pathOf(url.value)),
    ]);
  }

  /// Picking a folder gives its access.
  @override
  Future<Result<RootFolder?, FolderFailure>> pick({RootFolder? initialDirectory}) async {
    if (picked != null) granted = true;
    return Ok(picked);
  }

  @override
  Future<Result<Uint8List, FolderFailure>> read(
    RootFolder root,
    FilePath path,
  ) async {
    final file = File(path.value);
    if (!granted || !file.existsSync()) {
      return Err(FolderMissing(path.value));
    }
    return Ok(file.readAsBytesSync());
  }

  @override
  Future<Result<FolderImageRead, FolderFailure>> readImage(
    ArtworkUrl image, {
    ImageVersion? known,
  }) async {
    final bytes = images[_pathOf(image.value)];
    if (!granted || bytes == null) return Err(FolderMissing('$image'));
    final version = ImageVersion('$bytes');
    return Ok(
      FolderImageRead(
        bytes: version == known ? null : Uint8List.fromList(bytes),
        version: version,
      ),
    );
  }

  @override
  Future<Result<void, FolderFailure>> release() async {
    granted = false;
    released++;
    return const Ok(null);
  }

  @override
  Future<Result<void, FolderFailure>> save(
    File source,
    FilePath path, {
    required FileName part,
    required RootFolder root,
  }) async {
    final target = File(path.value);
    if (!granted || refuses(path.value) || target.existsSync() || !source.existsSync()) {
      return const Err(
        FolderCallFailed(
          cause: 'refused',
          operation: 'save',
        ),
      );
    }
    target.parent.createSync(recursive: true);
    source.copySync('${target.parent.path}/${part.value}').renameSync(path.value);
    return const Ok(null);
  }
}
