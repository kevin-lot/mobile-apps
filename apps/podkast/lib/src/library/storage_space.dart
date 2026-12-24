/// Free space on the device: see [StorageSpace].
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// How much room is left where files are saved.
abstract interface class StorageSpace {
  /// Bytes available at [path] to the app; null when unknown.
  Future<int?> freeBytes(String path);
}

/// `StatFs.availableBytes`, in `MainActivity`.
class DeviceStorageSpace implements StorageSpace {
  const DeviceStorageSpace();

  static const _channel = MethodChannel('podkast/storage');

  @override
  Future<int?> freeBytes(String path) async {
    try {
      return await _channel.invokeMethod<int>('freeBytes', {'path': path});
    } on PlatformException catch (e) {
      debugPrint('Free space unknown at $path: $e');
      return null;
    }
  }
}
