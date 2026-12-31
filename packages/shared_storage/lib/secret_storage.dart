/// The secrets of the user, for example the key of an API: see
/// [SecretStorage].
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The name of a secret in the storage. With another one, the user would lose
/// the secret.
extension type const SecretName(String value) {}

/// Short secret strings kept on the device.
abstract interface class SecretStorage {
  Future<void> delete(SecretName name);
  Future<String?> read(SecretName name);
  Future<void> write(
    SecretName name,
    String value,
  );
}

/// Encrypted on the device with the Android Keystore. Not in the phone's
/// backups.
class DeviceSecretStorage implements SecretStorage {
  const DeviceSecretStorage();

  static const _storage = FlutterSecureStorage();

  @override
  Future<void> delete(SecretName name) {
    return _storage.delete(key: name.value);
  }

  @override
  Future<String?> read(SecretName name) {
    return _storage.read(key: name.value);
  }

  @override
  Future<void> write(
    SecretName name,
    String value,
  ) {
    return _storage.write(key: name.value, value: value);
  }
}

/// In memory only: tests.
class MemorySecretStorage implements SecretStorage {
  final values = <SecretName, String>{};

  @override
  Future<void> delete(SecretName name) async {
    values.remove(name);
  }

  @override
  Future<String?> read(SecretName name) async {
    return values[name];
  }

  @override
  Future<void> write(
    SecretName name,
    String value,
  ) async {
    values[name] = value;
  }
}
