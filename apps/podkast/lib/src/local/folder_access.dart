/// The access to the podcasts folder: see [FolderAccess].
library;

import 'dart:io';

import 'package:flutter/services.dart';

import 'opened_file.dart';
import 'scanned_show.dart';

/// A file of the podcasts folder, as Android lists it.
typedef FolderFile = ({DateTime modified, String path, int sizeInBytes});

/// The [bytes] are null when the image still has the version known.
typedef FolderImageRead = ({Uint8List? bytes, String version});

/// Reads and writes the podcasts folder with the access that the user gives
/// when they pick it, the only one of the app. A path is the one of the phone.
abstract interface class FolderAccess {
  /// Deletes the file at [path] in the folder [root].
  Future<void> delete(String root, String path);

  /// The files directly in the folder [path] and, when [recursive], in all its
  /// folders. [path] is [root] or is in it. Throws [LocalFolderMissing].
  Future<List<FolderFile>> files(
    String root,
    String path, {
    required bool recursive,
  });

  /// The folder of the access that Android keeps for the app, if any. A pick
  /// whose answer did not come back gives one: see `LocalLibrary.findPicked`.
  Future<String?> grantedFolder();

  Future<bool> hasAccess(String folder);

  /// Opens the files at these addresses of [urlOf], for an isolate too: see
  /// [closeOpened]. Null for a file that does not open.
  Future<List<File?>> open(List<Uri> urls);

  /// The path of the folder that the user picks, with its access in place of
  /// the one before; null when cancelled.
  Future<String?> pick({String? initialDirectory});

  /// The bytes of the small file at [path], such as `.podkast.json`.
  Future<Uint8List> read(String root, String path);

  Future<FolderImageRead> readImage(Uri image, {String? known});

  /// Gives the access back to Android.
  Future<void> release();

  /// Copies [source] to the new file at [path], through the hidden file named
  /// [part]. Makes the folders of [path].
  Future<void> save(
    File source,
    String path, {
    required String part,
    required String root,
  });

  /// The address of the file at [path], for a player or an image.
  Uri urlOf(String root, String path);
}

/// The Storage Access Framework, in `PodcastsFolder.kt`.
class AndroidFolderAccess implements FolderAccess {
  const AndroidFolderAccess();

  static const _files = MethodChannel('podkast/folder');
  static const _picker = MethodChannel('podkast/folder_picker');

  /// The storage of the user: the first one is 0, a work profile is another.
  static final _storage = RegExp(r'^/storage/emulated/\d+/');

  static String _idOf(String path) => Uri.encodeComponent(
    'primary:${path.replaceFirst(_storage, '').replaceFirst(RegExp(r'/+$'), '')}',
  );

  @override
  Future<void> delete(String root, String path) =>
      _files.invokeMethod<void>('delete', {'url': '${urlOf(root, path)}'});

  @override
  Future<List<FolderFile>> files(
    String root,
    String path, {
    required bool recursive,
  }) async {
    final List<Map<Object?, Object?>>? found;
    try {
      found = await _files.invokeListMethod('files', {
        'path': path,
        'recursive': recursive,
        'root': root,
      });
    } on PlatformException catch (e) {
      // Refused: the user took the access back.
      if (const {'missing', 'refused'}.contains(e.code)) {
        throw LocalFolderMissing(path);
      }
      rethrow;
    }
    return [
      for (final file in found ?? const <Map<Object?, Object?>>[])
        (
          modified: DateTime.fromMillisecondsSinceEpoch(
            file['modified']! as int,
          ),
          path: file['path']! as String,
          sizeInBytes: file['size']! as int,
        ),
    ];
  }

  @override
  Future<String?> grantedFolder() => _files.invokeMethod<String>('granted');

  @override
  Future<bool> hasAccess(String folder) async =>
      await _files.invokeMethod<bool>('hasAccess', {'folder': folder}) ?? false;

  @override
  Future<List<File?>> open(List<Uri> urls) async {
    final opened = await _files.invokeListMethod<int>('open', {
      'urls': [for (final url in urls) '$url'],
    });
    return [
      for (final (i, descriptor) in opened!.indexed)
        descriptor < 0
            ? null
            : OpenedFile('${urls[i]}', descriptor: descriptor),
    ];
  }

  @override
  Future<String?> pick({String? initialDirectory}) =>
      _picker.invokeMethod<String>('pick', {
        // A standard folder that exists on every phone.
        'current': initialDirectory ?? '/storage/emulated/0/Podcasts',
      });

  @override
  Future<Uint8List> read(String root, String path) async {
    final read = await _files.invokeMapMethod<String, Object?>('read', {
      'known': null,
      'url': '${urlOf(root, path)}',
    });
    return read!['bytes']! as Uint8List;
  }

  @override
  Future<FolderImageRead> readImage(Uri image, {String? known}) async {
    final read = await _files.invokeMapMethod<String, Object?>('read', {
      'known': known,
      'url': '$image',
    });
    return (
      bytes: read!['bytes'] as Uint8List?,
      version: read['version']! as String,
    );
  }

  @override
  Future<void> release() => _files.invokeMethod<void>('release');

  @override
  Future<void> save(
    File source,
    String path, {
    required String part,
    required String root,
  }) => _files.invokeMethod<void>('save', {
    'part': part,
    'path': path,
    'root': root,
    'source': source.path,
  });

  /// As `DocumentsContract.buildDocumentUriUsingTree` makes it.
  @override
  Uri urlOf(String root, String path) => Uri.parse(
    'content://com.android.externalstorage.documents/'
    'tree/${_idOf(root)}/document/${_idOf(path)}',
  );
}
