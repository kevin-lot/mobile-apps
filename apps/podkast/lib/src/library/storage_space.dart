/// Free space on the device: see [StorageSpace].
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/paths.dart';

/// How much room is left where files are saved.
abstract interface class StorageSpace {
  /// Bytes available at [folder] to the app; null when unknown.
  Future<int?> freeBytes(RootFolder folder);
}

/// `StatFs.availableBytes`, in `MainActivity`.
class DeviceStorageSpace implements StorageSpace {
  const DeviceStorageSpace();

  static const _channel = MethodChannel('podkast/storage');

  @override
  Future<int?> freeBytes(RootFolder folder) async {
    try {
      return await _channel.invokeMethod<int>('freeBytes', {
        'path': folder.value,
      });
    } on PlatformException catch (e) {
      debugPrint('Free space unknown at ${folder.value}: $e');
      return null;
    }
  }
}
