/// The access to the podcasts folder: see [FolderAccess].
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:shared_result/result.dart';

import '../models/addresses.dart';
import '../models/byte_size.dart';
import '../models/paths.dart';
import '../models/versions.dart';
import 'folder_failure.dart';
import 'opened_file.dart';

/// A file of the podcasts folder, as Android lists it.
extension type const FolderFile._(
  ({DateTime modified, FilePath path, ByteSize sizeInBytes}) _value,
) {
  const FolderFile({
    required DateTime modified,
    required FilePath path,
    required ByteSize sizeInBytes,
  }) : this._((modified: modified, path: path, sizeInBytes: sizeInBytes));

  DateTime get modified {
    return _value.modified;
  }

  FilePath get path {
    return _value.path;
  }

  ByteSize get sizeInBytes {
    return _value.sizeInBytes;
  }
}

extension type const FolderImageRead._(
  ({Uint8List? bytes, ImageVersion version}) _value,
) {
  const FolderImageRead({
    required Uint8List? bytes,
    required ImageVersion version,
  }) : this._((bytes: bytes, version: version));

  /// Null when the image still has the version known.
  Uint8List? get bytes {
    return _value.bytes;
  }

  ImageVersion get version {
    return _value.version;
  }
}

/// The podcasts folder, with the access that the user gives when they pick it.
/// The app has no other access. A path is the one of the phone.
abstract interface class FolderAccess {
  /// The address of the audio file at [path], for a player.
  AudioUrl audioUrlOf(
    RootFolder root,
    FilePath path,
  );

  /// Deletes the file at [path] in the folder [root].
  Future<Result<void, FolderFailure>> delete(
    RootFolder root,
    FilePath path,
  );

  /// The files directly in [folder] and, when [recursive], in all its folders.
  Future<Result<List<FolderFile>, FolderFailure>> files(
    RootFolder root,
    ShowFolder folder, {
    required bool recursive,
  });

  /// The folder of the access that Android keeps for the app, if any. A pick
  /// whose answer did not come back gives one: see `LocalLibrary.findPicked`.
  Future<Result<RootFolder?, FolderFailure>> grantedFolder();

  Future<Result<bool, FolderFailure>> hasAccess(RootFolder folder);

  /// The address of the image file at [path].
  ArtworkUrl imageUrlOf(
    RootFolder root,
    FilePath path,
  );

  /// Opens the files at these addresses of [audioUrlOf], for an isolate too: see
  /// [closeOpened]. Null for a file that does not open.
  Future<Result<List<File?>, FolderFailure>> open(List<AudioUrl> urls);

  /// The path of the folder that the user picks, with its access in place of
  /// the one before; null when cancelled.
  Future<Result<RootFolder?, FolderFailure>> pick({RootFolder? initialDirectory});

  /// The bytes of the small file at [path], such as `.podkast.json`.
  Future<Result<Uint8List, FolderFailure>> read(
    RootFolder root,
    FilePath path,
  );

  Future<Result<FolderImageRead, FolderFailure>> readImage(
    ArtworkUrl image, {
    ImageVersion? known,
  });

  /// Gives the access back to Android.
  Future<Result<void, FolderFailure>> release();

  /// Copies [source] to the new file at [path], through the hidden file named
  /// [part]. Makes the folders of [path].
  Future<Result<void, FolderFailure>> save(
    File source,
    FilePath path, {
    required FileName part,
    required RootFolder root,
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
        _ => FolderCallFailed(cause: e.message, operation: operation),
      });
    }
  }

  /// Null when Android gives a path that is not the path of a file.
  static FolderFile? _fileOf(Map<Object?, Object?> file) {
    if (file case {
      'modified': final int modified,
      'path': final String path,
      'size': final int size,
    }) {
      final filePath = FilePath.tryParse(path);
      if (filePath == null) return null;
      return FolderFile(
        modified: DateTime.fromMillisecondsSinceEpoch(modified),
        path: filePath,
        sizeInBytes: ByteSize.tryParse(size) ?? ByteSize.zero,
      );
    }
    throw StateError('PodcastsFolder.kt gives a date, a path and a size');
  }

  static String _idOf(String path) {
    return Uri.encodeComponent('primary:${path.replaceFirst(_storage, '')}');
  }

  /// As `DocumentsContract.buildDocumentUriUsingTree` makes it.
  static Uri _urlOf(
    RootFolder root,
    FilePath path,
  ) {
    return Uri.parse(
      'content://com.android.externalstorage.documents/'
      'tree/${_idOf(root.value)}/document/${_idOf(path.value)}',
    );
  }

  @override
  AudioUrl audioUrlOf(
    RootFolder root,
    FilePath path,
  ) {
    return AudioUrl(_urlOf(root, path));
  }

  @override
  Future<Result<void, FolderFailure>> delete(
    RootFolder root,
    FilePath path,
  ) {
    return _asked(
      'delete',
      _files.invokeMethod<void>(
        'delete',
        {'url': '${_urlOf(root, path)}'},
      ),
      path: path.value,
    );
  }

  @override
  Future<Result<List<FolderFile>, FolderFailure>> files(
    RootFolder root,
    ShowFolder folder, {
    required bool recursive,
  }) async {
    final found = await _asked(
      'files',
      _files.invokeListMethod<Map<Object?, Object?>>(
        'files',
        {
          'path': folder.value,
          'recursive': recursive,
          'root': root.value,
        },
      ),
      path: folder.value,
    );
    return found.map(
      (files) => [
        for (final file in files ?? const <Map<Object?, Object?>>[]) ?_fileOf(file),
      ],
    );
  }

  @override
  Future<Result<RootFolder?, FolderFailure>> grantedFolder() async {
    final path = await _asked(
      'granted',
      _files.invokeMethod<String>('granted'),
      path: '',
    );
    return path.map(RootFolder.tryParse);
  }

  @override
  Future<Result<bool, FolderFailure>> hasAccess(RootFolder folder) async {
    final has = await _asked(
      'hasAccess',
      _files.invokeMethod<bool>('hasAccess', {'folder': folder.value}),
      path: folder.value,
    );
    return has.map((has) => has ?? false);
  }

  @override
  ArtworkUrl imageUrlOf(
    RootFolder root,
    FilePath path,
  ) {
    return ArtworkUrl(_urlOf(root, path));
  }

  @override
  Future<Result<List<File?>, FolderFailure>> open(List<AudioUrl> urls) async {
    final opened = await _asked(
      'open',
      _files.invokeListMethod<int>(
        'open',
        {
          'urls': [for (final url in urls) '$url'],
        },
      ),
      path: '',
    );
    return opened.map(
      (opened) => switch (opened) {
        final opened? => [
          for (final (i, descriptor) in opened.indexed)
            switch (FileDescriptor.tryParse(descriptor)) {
              final descriptor? => OpenedFile('${urls[i]}', descriptor: descriptor),
              null => null,
            },
        ],
        null => throw StateError('PodcastsFolder.kt gives a list'),
      },
    );
  }

  @override
  Future<Result<RootFolder?, FolderFailure>> pick({RootFolder? initialDirectory}) async {
    try {
      final path = await _picker.invokeMethod<String>(
        'pick',
        {
          // A standard folder that exists on every phone.
          'current': initialDirectory?.value ?? '/storage/emulated/0/Podcasts',
        },
      );
      final folder = RootFolder.tryParse(path);
      if (path != null && folder == null) {
        return Err(FolderNotPicked('Not a folder: $path'));
      }
      return Ok(folder);
    } on PlatformException catch (e) {
      return Err(FolderNotPicked(e.message));
    }
  }

  @override
  Future<Result<Uint8List, FolderFailure>> read(
    RootFolder root,
    FilePath path,
  ) async {
    final read = await _asked(
      'read',
      _files.invokeMapMethod<String, Object?>(
        'read',
        {
          'known': null,
          'url': '${_urlOf(root, path)}',
        },
      ),
      path: path.value,
    );
    return read.map(
      (read) => switch (read) {
        {'bytes': final Uint8List bytes} => bytes,
        _ => throw StateError('PodcastsFolder.kt gives the bytes'),
      },
    );
  }

  @override
  Future<Result<FolderImageRead, FolderFailure>> readImage(
    ArtworkUrl image, {
    ImageVersion? known,
  }) async {
    final read = await _asked(
      'read',
      _files.invokeMapMethod<String, Object?>(
        'read',
        {
          'known': known?.value,
          'url': '$image',
        },
      ),
      path: '$image',
    );
    return read.map(
      (read) => switch (read) {
        {'bytes': final Uint8List bytes, 'version': final String version} => FolderImageRead(
          bytes: bytes,
          version: ImageVersion(version),
        ),
        // The known version: Android does not read the bytes.
        {'version': final String version} => FolderImageRead(
          bytes: null,
          version: ImageVersion(version),
        ),
        _ => throw StateError('PodcastsFolder.kt gives a version'),
      },
    );
  }

  @override
  Future<Result<void, FolderFailure>> release() {
    return _asked(
      'release',
      _files.invokeMethod<void>('release'),
      path: '',
    );
  }

  @override
  Future<Result<void, FolderFailure>> save(
    File source,
    FilePath path, {
    required FileName part,
    required RootFolder root,
  }) {
    return _asked(
      'save',
      _files.invokeMethod<void>(
        'save',
        {
          'part': part.value,
          'path': path.value,
          'root': root.value,
          'source': source.path,
        },
      ),
      path: path.value,
    );
  }
}
