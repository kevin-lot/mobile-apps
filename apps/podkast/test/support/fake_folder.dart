/// The images of the podcasts folder, without Android.
library;

import 'package:flutter/services.dart';
import 'package:podkast/src/local/folder_access.dart';

class FakeFolderAccess implements FolderAccess {
  FakeFolderAccess({this.granted = true});

  /// The bytes of each image, by path. New bytes are a new version.
  final files = <String, List<int>>{};

  bool granted;

  /// What the user picks; null: they cancel.
  String? picked;

  static Uri urlOf(String path) =>
      Uri.parse('content://folder/document/${Uri.encodeComponent(path)}');

  static String _parent(String path) =>
      path.substring(0, path.lastIndexOf('/').clamp(0, path.length));

  @override
  Future<bool> canReadImages(String folder) async => granted;

  @override
  Future<List<FolderImage>> images(
    String folder, {
    required bool subfolders,
  }) async => [
    if (granted)
      for (final path in files.keys)
        if (_parent(path) == folder ||
            subfolders && _parent(_parent(path)) == folder)
          (folder: _parent(path), name: path.split('/').last, url: urlOf(path)),
  ];

  /// Picking a folder gives the access to its images.
  @override
  Future<String?> pick({String? initialDirectory}) async {
    if (picked != null) granted = true;
    return picked;
  }

  @override
  Future<FolderImageRead> read(Uri image, {String? known}) async {
    final bytes = files[Uri.decodeComponent(image.pathSegments.last)];
    if (!granted || bytes == null) throw PlatformException(code: 'unreadable');
    final version = '$bytes';
    return (
      bytes: version == known ? null : Uint8List.fromList(bytes),
      version: version,
    );
  }
}
