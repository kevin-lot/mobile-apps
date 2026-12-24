/// Free space on the device: see [StorageSpace].
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/byte_size.dart';
import '../models/paths.dart';

/// How much room is left where files are saved.
abstract interface class StorageSpace {
  /// The space available at [folder] to the app; null when unknown.
  Future<ByteSize?> freeBytes(RootFolder folder);
}

/// `StatFs.availableBytes`, in `MainActivity`.
class DeviceStorageSpace implements StorageSpace {
  const DeviceStorageSpace();

  static const _channel = MethodChannel('podkast/storage');

  @override
  Future<ByteSize?> freeBytes(RootFolder folder) async {
    try {
      final free = await _channel.invokeMethod<int>('freeBytes', {
        'path': folder.value,
      });
      return ByteSize.tryParse(free);
    } on PlatformException catch (e) {
      debugPrint('Free space unknown at ${folder.value}: $e');
      return null;
    }
  }
}
