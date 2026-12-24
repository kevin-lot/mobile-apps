/// The podcasts folder without Android: the files of the disk, and images in
/// memory.
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:podkast/src/local/folder_access.dart';
import 'package:podkast/src/local/scanned_show.dart';

class FakeFolderAccess implements FolderAccess {
  FakeFolderAccess({this.granted = true});

  /// The bytes of each image, by path. New bytes are a new version.
  final images = <String, List<int>>{};

  /// What [open] was asked for, one list for each call.
  final opened = <List<Uri>>[];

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
  Future<void> delete(String root, String path) async =>
      File(path).deleteSync();

  @override
  Future<List<FolderFile>> files(
    String root,
    String path, {
    required bool recursive,
  }) async {
    final folder = Directory(path);
    if (!granted || !folder.existsSync()) throw LocalFolderMissing(path);
    return [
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
    ];
  }

  @override
  Future<String?> grantedFolder() async => granted ? kept : null;

  @override
  Future<bool> hasAccess(String folder) async {
    await asking;
    return granted && !readOnly;
  }

  @override
  Future<List<File?>> open(List<Uri> urls) async {
    opened.add(urls);
    return [
      for (final url in urls) refuses(_pathOf(url)) ? null : File(_pathOf(url)),
    ];
  }

  /// Picking a folder gives its access.
  @override
  Future<String?> pick({String? initialDirectory}) async {
    if (picked != null) granted = true;
    return picked;
  }

  @override
  Future<Uint8List> read(String root, String path) async {
    final file = File(path);
    if (!granted || !file.existsSync()) {
      throw PlatformException(code: 'missing');
    }
    return file.readAsBytesSync();
  }

  @override
  Future<FolderImageRead> readImage(Uri image, {String? known}) async {
    final bytes = images[_pathOf(image)];
    if (!granted || bytes == null) throw PlatformException(code: 'missing');
    final version = '$bytes';
    return FolderImageRead(
      bytes: version == known ? null : Uint8List.fromList(bytes),
      version: version,
    );
  }

  @override
  Future<void> release() async {
    granted = false;
    released++;
  }

  @override
  Future<void> save(
    File source,
    String path, {
    required String part,
    required String root,
  }) async {
    final target = File(path);
    if (!granted || refuses(path) || target.existsSync()) {
      throw PlatformException(code: 'failed');
    }
    target.parent.createSync(recursive: true);
    source.copySync('${target.parent.path}/$part').renameSync(path);
  }

  @override
  Uri urlOf(String root, String path) => addressOf(path);
}
