/// The secrets of the user, for example the key of an API: see
/// [SecretStorage].
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Short secret strings kept on the device.
abstract interface class SecretStorage {
  Future<void> delete(String name);
  Future<String?> read(String name);
  Future<void> write(String name, String value);
}

/// Encrypted on the device with the Android Keystore. Not in the phone's
/// backups.
class DeviceSecretStorage implements SecretStorage {
  const DeviceSecretStorage();

  static const _storage = FlutterSecureStorage();

  @override
  Future<void> delete(String name) => _storage.delete(key: name);

  @override
  Future<String?> read(String name) => _storage.read(key: name);

  @override
  Future<void> write(String name, String value) =>
      _storage.write(key: name, value: value);
}

/// In memory only: tests.
class MemorySecretStorage implements SecretStorage {
  final values = <String, String>{};

  @override
  Future<void> delete(String name) async => values.remove(name);

  @override
  Future<String?> read(String name) async => values[name];

  @override
  Future<void> write(String name, String value) async => values[name] = value;
}
