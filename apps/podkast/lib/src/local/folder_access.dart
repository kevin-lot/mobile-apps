/// The access to the images of the podcasts folder: see [FolderAccess].
library;

import 'package:flutter/services.dart';

/// An image of the folder at the path [folder]. [url] is a `content:` address:
/// only [FolderAccess.read] opens it.
typedef FolderImage = ({String folder, String name, Uri url});

/// The [bytes] are null when the image still has the version known.
typedef FolderImageRead = ({Uint8List? bytes, String version});

/// Android hides the images of a folder from an app that reads audio files.
/// It shows them when the user picks the folder for this app.
abstract interface class FolderAccess {
  Future<bool> canReadImages(String folder);

  /// The images directly in [folder] and, with [subfolders], in each of its
  /// folders. None without the access.
  Future<List<FolderImage>> images(String folder, {required bool subfolders});

  /// The path of the folder that the user picks, and the access to its images;
  /// null when cancelled.
  Future<String?> pick({String? initialDirectory});

  Future<FolderImageRead> read(Uri image, {String? known});
}

/// The Storage Access Framework, in `PodcastsFolder.kt`.
class AndroidFolderAccess implements FolderAccess {
  const AndroidFolderAccess();

  static const _folder = MethodChannel('podkast/folder');
  static const _images = MethodChannel('podkast/folder_images');

  @override
  Future<bool> canReadImages(String folder) async =>
      await _folder.invokeMethod<bool>('canRead', {'folder': folder}) ?? false;

  @override
  Future<List<FolderImage>> images(
    String folder, {
    required bool subfolders,
  }) async {
    final found = await _images.invokeListMethod<Map<Object?, Object?>>(
      'images',
      {'folder': folder, 'subfolders': subfolders},
    );
    return [
      for (final image in found ?? const <Map<Object?, Object?>>[])
        (
          folder: image['folder']! as String,
          name: image['name']! as String,
          url: Uri.parse(image['url']! as String),
        ),
    ];
  }

  @override
  Future<String?> pick({String? initialDirectory}) =>
      _folder.invokeMethod<String>('pick', {'current': initialDirectory});

  @override
  Future<FolderImageRead> read(Uri image, {String? known}) async {
    final read = await _images.invokeMapMethod<String, Object?>('read', {
      'known': known,
      'url': '$image',
    });
    return (
      bytes: read!['bytes'] as Uint8List?,
      version: read['version']! as String,
    );
  }
}
