import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_storage/secret_storage.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  for (final (name, create) in [
    ('the device', DeviceSecretStorage.new),
    ('the memory', MemorySecretStorage.new),
  ]) {
    test(
      '$name keeps a secret under its name, until its removal',
      () async {
        final SecretStorage storage = create();
        expect(
          await storage.read(const SecretName('a')),
          isNull,
        );

        await storage.write(const SecretName('a'), 'one');
        await storage.write(const SecretName('b'), 'two');
        expect(
          await storage.read(const SecretName('a')),
          'one',
        );

        await storage.delete(const SecretName('a'));
        expect(
          await storage.read(const SecretName('a')),
          isNull,
        );
        expect(
          await storage.read(const SecretName('b')),
          'two',
        );
      },
    );
  }
}
