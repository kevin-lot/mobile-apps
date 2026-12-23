import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_storage/secret_storage.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  for (final (name, create) in [
    ('the device', DeviceSecretStorage.new),
    ('the memory', MemorySecretStorage.new),
  ]) {
    test('$name keeps a secret under its name, until its removal', () async {
      final SecretStorage storage = create();
      expect(await storage.read('a'), isNull);

      await storage.write('a', 'one');
      await storage.write('b', 'two');
      expect(await storage.read('a'), 'one');

      await storage.delete('a');
      expect(await storage.read('a'), isNull);
      expect(await storage.read('b'), 'two');
    });
  }
}
