/// The access to the podcasts folder: see [FolderAccess].
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_result/result.dart';

import '../models/addresses.dart';
import 'folder_failure.dart';
import 'opened_file.dart';

/// A file of the podcasts folder, as Android lists it.
extension type const FolderFile._(
  ({DateTime modified, String path, int sizeInBytes}) _value,
) {
  const FolderFile({
    required DateTime modified,
    required String path,
    required int sizeInBytes,
  }) : this._((modified: modified, path: path, sizeInBytes: sizeInBytes));

  DateTime get modified => _value.modified;

  String get path => _value.path;

  int get sizeInBytes => _value.sizeInBytes;
}

extension type const FolderImageRead._(
  ({Uint8List? bytes, String version}) _value,
) {
  const FolderImageRead({required Uint8List? bytes, required String version})
    : this._((bytes: bytes, version: version));

  /// Null when the image still has the version known.
  Uint8List? get bytes => _value.bytes;

  String get version => _value.version;
}

/// The podcasts folder, with the access that the user gives when they pick it.
/// The app has no other access. A path is the one of the phone.
abstract interface class FolderAccess {
  /// The address of the audio file at [path], for a player.
  AudioUrl audioUrlOf(String root, String path);

  /// Deletes the file at [path] in the folder [root].
  Future<Result<void, FolderFailure>> delete(String root, String path);

  /// The files directly in the folder [path] and, when [recursive], in all its
  /// folders. [path] is [root] or is in it.
  Future<Result<List<FolderFile>, FolderFailure>> files(
    String root,
    String path, {
    required bool recursive,
  });

  /// The folder of the access that Android keeps for the app, if any. A pick
  /// whose answer did not come back gives one: see `LocalLibrary.findPicked`.
  Future<Result<String?, FolderFailure>> grantedFolder();

  Future<Result<bool, FolderFailure>> hasAccess(String folder);

  /// The address of the image file at [path].
  ArtworkUrl imageUrlOf(String root, String path);

  /// Opens the files at these addresses of [audioUrlOf], for an isolate too: see
  /// [closeOpened]. Null for a file that does not open.
  Future<Result<List<File?>, FolderFailure>> open(List<AudioUrl> urls);

  /// The path of the folder that the user picks, with its access in place of
  /// the one before; null when cancelled.
  Future<Result<String?, FolderFailure>> pick({String? initialDirectory});

  /// The bytes of the small file at [path], such as `.podkast.json`.
  Future<Result<Uint8List, FolderFailure>> read(String root, String path);

  Future<Result<FolderImageRead, FolderFailure>> readImage(
    ArtworkUrl image, {
    String? known,
  });

  /// Gives the access back to Android.
  Future<Result<void, FolderFailure>> release();

  /// Copies [source] to the new file at [path], through the hidden file named
  /// [part]. Makes the folders of [path].
  Future<Result<void, FolderFailure>> save(
    File source,
    String path, {
    required String part,
    required String root,
  });
}

/// The Storage Access Framework, in `PodcastsFolder.kt`.
class AndroidFolderAccess implements FolderAccess {
  const AndroidFolderAccess();

  static const _files = MethodChannel('podkast/folder');
  static const _picker = MethodChannel('podkast/folder_picker');

  /// The storage of the user: the first one is 0, a work profile is another.
  static final _storage = RegExp(r'^/storage/emulated/\d+/');

  /// The [answer] of Android to [operation], for the file or the folder at
  /// [path].
  static Future<Result<T, FolderFailure>> _asked<T>(
    String operation,
    Future<T> answer, {
    required String path,
  }) async {
    try {
      return Ok(await answer);
    } on PlatformException catch (e) {
      return Err(switch (e.code) {
        // Refused: the user took the access back.
        'missing' || 'refused' => FolderMissing(path),
        _ => FolderCallFailed(operation, e.message),
      });
    }
  }

  static String _idOf(String path) => Uri.encodeComponent(
    'primary:${path.replaceFirst(_storage, '').replaceFirst(RegExp(r'/+$'), '')}',
  );

  /// As `DocumentsContract.buildDocumentUriUsingTree` makes it.
  static Uri _urlOf(String root, String path) => Uri.parse(
    'content://com.android.externalstorage.documents/'
    'tree/${_idOf(root)}/document/${_idOf(path)}',
  );

  @override
  AudioUrl audioUrlOf(String root, String path) => AudioUrl(_urlOf(root, path));

  @override
  Future<Result<void, FolderFailure>> delete(String root, String path) =>
      _asked(
        'delete',
        _files.invokeMethod<void>('delete', {'url': '${_urlOf(root, path)}'}),
        path: path,
      );

  @override
  Future<Result<List<FolderFile>, FolderFailure>> files(
    String root,
    String path, {
    required bool recursive,
  }) async {
    final found = await _asked(
      'files',
      _files.invokeListMethod<Map<Object?, Object?>>('files', {
        'path': path,
        'recursive': recursive,
        'root': root,
      }),
      path: path,
    );
    return found.map(
      (files) => [
        for (final file in files ?? const <Map<Object?, Object?>>[])
          FolderFile(
            modified: DateTime.fromMillisecondsSinceEpoch(
              file['modified']! as int,
            ),
            path: file['path']! as String,
            sizeInBytes: file['size']! as int,
          ),
      ],
    );
  }

  @override
  Future<Result<String?, FolderFailure>> grantedFolder() =>
      _asked('granted', _files.invokeMethod<String>('granted'), path: '');

  @override
  Future<Result<bool, FolderFailure>> hasAccess(String folder) async {
    final has = await _asked(
      'hasAccess',
      _files.invokeMethod<bool>('hasAccess', {'folder': folder}),
      path: folder,
    );
    return has.map((has) => has ?? false);
  }

  @override
  ArtworkUrl imageUrlOf(String root, String path) =>
      ArtworkUrl(_urlOf(root, path));

  @override
  Future<Result<List<File?>, FolderFailure>> open(List<AudioUrl> urls) async {
    final opened = await _asked(
      'open',
      _files.invokeListMethod<int>('open', {
        'urls': [for (final url in urls) '$url'],
      }),
      path: '',
    );
    return opened.map(
      (opened) => [
        for (final (i, descriptor) in opened!.indexed)
          descriptor < 0
              ? null
              : OpenedFile('${urls[i]}', descriptor: descriptor),
      ],
    );
  }

  @override
  Future<Result<String?, FolderFailure>> pick({
    String? initialDirectory,
  }) async {
    try {
      final path = await _picker.invokeMethod<String>('pick', {
        // A standard folder that exists on every phone.
        'current': initialDirectory ?? '/storage/emulated/0/Podcasts',
      });
      return Ok(path);
    } on PlatformException catch (e) {
      return Err(FolderNotPicked(e.message));
    }
  }

  @override
  Future<Result<Uint8List, FolderFailure>> read(
    String root,
    String path,
  ) async {
    final read = await _asked(
      'read',
      _files.invokeMapMethod<String, Object?>('read', {
        'known': null,
        'url': '${_urlOf(root, path)}',
      }),
      path: path,
    );
    return read.map((read) => read!['bytes']! as Uint8List);
  }

  @override
  Future<Result<FolderImageRead, FolderFailure>> readImage(
    ArtworkUrl image, {
    String? known,
  }) async {
    final read = await _asked(
      'read',
      _files.invokeMapMethod<String, Object?>('read', {
        'known': known,
        'url': '$image',
      }),
      path: '$image',
    );
    return read.map(
      (read) => FolderImageRead(
        bytes: read!['bytes'] as Uint8List?,
        version: read['version']! as String,
      ),
    );
  }

  @override
  Future<Result<void, FolderFailure>> release() =>
      _asked('release', _files.invokeMethod<void>('release'), path: '');

  @override
  Future<Result<void, FolderFailure>> save(
    File source,
    String path, {
    required String part,
    required String root,
  }) => _asked(
    'save',
    _files.invokeMethod<void>('save', {
      'part': part,
      'path': path,
      'root': root,
      'source': source.path,
    }),
    path: path,
  );
}
