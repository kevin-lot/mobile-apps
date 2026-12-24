/// The podcasts folder without Android: the files of the disk, and images in
/// memory.
library;

import 'dart:io';

import 'dart:typed_data';

import 'package:podkast/src/local/folder_access.dart';
import 'package:podkast/src/local/folder_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:shared_result/result.dart';

class FakeFolderAccess implements FolderAccess {
  FakeFolderAccess({this.granted = true});

  /// The bytes of each image, by path. New bytes are a new version.
  final images = <String, List<int>>{};

  /// What [open] was asked for, one list for each call.
  final opened = <List<AudioUrl>>[];

  /// Files that Android lists but does not open, or does not write.
  bool Function(String path) refuses = (_) => false;

  var released = 0;

  /// An access to read only, that an old version took.
  var readOnly = false;

  /// What [hasAccess] waits for.
  Future<void>? asking;

  bool granted;

  /// The folder of the access that Android keeps, when the app lost the
  /// answer of the picker.
  String? kept;

  /// What the user picks; null: they cancel.
  String? picked;

  static Uri addressOf(String path) =>
      Uri.parse('content://folder/document/${Uri.encodeComponent(path)}');

  static String _parent(String path) =>
      path.substring(0, path.lastIndexOf('/'));

  static String _pathOf(Uri url) =>
      Uri.decodeComponent(url.path.split('/').last);

  @override
  AudioUrl audioUrlOf(String root, String path) => AudioUrl(addressOf(path));

  @override
  Future<Result<void, FolderFailure>> delete(String root, String path) async {
    final file = File(path);
    if (!file.existsSync()) return Err(FolderMissing(path));
    file.deleteSync();
    return const Ok(null);
  }

  @override
  Future<Result<List<FolderFile>, FolderFailure>> files(
    String root,
    String path, {
    required bool recursive,
  }) async {
    final folder = Directory(path);
    if (!granted || !folder.existsSync()) return Err(FolderMissing(path));
    return Ok([
      for (final entity in folder.listSync(recursive: recursive))
        if (entity is File)
          FolderFile(
            modified: entity.lastModifiedSync(),
            path: entity.path,
            sizeInBytes: entity.lengthSync(),
          ),
      for (final MapEntry(key: image, value: bytes) in images.entries)
        if (recursive ? image.startsWith('$path/') : _parent(image) == path)
          FolderFile(
            modified: DateTime(2026),
            path: image,
            sizeInBytes: bytes.length,
          ),
    ]);
  }

  @override
  Future<Result<String?, FolderFailure>> grantedFolder() async =>
      Ok(granted ? kept : null);

  @override
  Future<Result<bool, FolderFailure>> hasAccess(String folder) async {
    await asking;
    return Ok(granted && !readOnly);
  }

  @override
  ArtworkUrl imageUrlOf(String root, String path) =>
      ArtworkUrl(addressOf(path));

  @override
  Future<Result<List<File?>, FolderFailure>> open(List<AudioUrl> urls) async {
    opened.add(urls);
    return Ok([
      for (final url in urls)
        refuses(_pathOf(url.value)) ? null : File(_pathOf(url.value)),
    ]);
  }

  /// Picking a folder gives its access.
  @override
  Future<Result<String?, FolderFailure>> pick({
    String? initialDirectory,
  }) async {
    if (picked != null) granted = true;
    return Ok(picked);
  }

  @override
  Future<Result<Uint8List, FolderFailure>> read(
    String root,
    String path,
  ) async {
    final file = File(path);
    if (!granted || !file.existsSync()) return Err(FolderMissing(path));
    return Ok(file.readAsBytesSync());
  }

  @override
  Future<Result<FolderImageRead, FolderFailure>> readImage(
    ArtworkUrl image, {
    String? known,
  }) async {
    final bytes = images[_pathOf(image.value)];
    if (!granted || bytes == null) return Err(FolderMissing('$image'));
    final version = '$bytes';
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
    String path, {
    required String part,
    required String root,
  }) async {
    final target = File(path);
    if (!granted ||
        refuses(path) ||
        target.existsSync() ||
        !source.existsSync()) {
      return const Err(FolderCallFailed('save', 'refused'));
    }
    target.parent.createSync(recursive: true);
    source.copySync('${target.parent.path}/$part').renameSync(path);
    return const Ok(null);
  }
}
