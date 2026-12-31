import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/api_key.dart';
import 'package:shared_storage/secret_storage.dart';

/// A storage whose reads fail: its Keystore key is lost.
class _BrokenStorage extends MemorySecretStorage {
  @override
  Future<String?> read(SecretName name) async {
    throw PlatformException(code: 'decrypt');
  }
}

void main() {
  late MemorySecretStorage storage;

  setUp(() => storage = MemorySecretStorage());

  test(
    'a key is kept without its spaces, and read at the next start',
    () async {
      final store = ApiKeyStore.portal(storage);
      await store.save('  a-key \n');
      expect(store.key?.value, 'a-key');

      final next = ApiKeyStore.portal(storage);
      await next.load();
      expect(next.key?.value, 'a-key');
    },
  );

  test(
    'a key never shows its value',
    () {
      expect(
        '${PortalKey.tryParse('a-secret')}',
        isNot(contains('a-secret')),
      );
    },
  );

  test(
    'the keys of two sources are never the same key',
    () {
      expect(
        PortalKey.tryParse('a-key'),
        isNot(RainbowKey.tryParse('a-key')),
      );
    },
  );

  test(
    'a key has only what a header accepts',
    () {
      expect(
        PortalKey.tryParse(' a-\u200bkey\u00e9\n')?.value,
        'a-key',
      );
      expect(PortalKey.tryParse(' \u00e9 '), isNull);
      expect(
        PortalKey.tryParse('a-key'),
        PortalKey.tryParse(' a-key '),
      );
    },
  );

  test(
    'a stored key is read by its name, and cleaned',
    () async {
      // The name in the storage does not change: the user would lose the key.
      storage.values[const SecretName('meteo_france_portal_key')] = ' a-\u200bkey\n';
      final store = ApiKeyStore.portal(storage);
      await store.load();
      expect(store.key?.value, 'a-key');
    },
  );

  test(
    'the stored key of Rainbow is read by its name',
    () async {
      storage.values[const SecretName('rainbow_key')] = 'a-key';
      final store = ApiKeyStore.rainbow(storage);
      await store.load();
      expect(store.key?.value, 'a-key');
    },
  );

  test(
    'each source has its own key',
    () async {
      await ApiKeyStore.portal(storage).save('a-portal-key');
      final rainbow = ApiKeyStore.rainbow(storage);
      await rainbow.load();
      expect(rainbow.key, isNull);
      await rainbow.save('a-rainbow-key');
      final portal = ApiKeyStore.portal(storage);
      await portal.load();
      expect(portal.key?.value, 'a-portal-key');
    },
  );

  test(
    'an empty key, or Remove, forgets the key',
    () async {
      final store = ApiKeyStore.portal(storage);
      await store.save('a-key');
      await store.save('  ');
      expect(store.key, isNull);
      await store.save('a-key');
      await store.remove();
      expect(store.key, isNull);
      expect(storage.values, isEmpty);

      final next = ApiKeyStore.portal(storage);
      await next.load();
      expect(next.key, isNull);
    },
  );

  test(
    'the listeners know each change',
    () async {
      final store = ApiKeyStore.portal(storage);
      var changes = 0;
      store.addListener(() => changes++);
      await store.save('a-key');
      await store.remove();
      expect(changes, 2);
    },
  );

  test(
    'the storage does not answer: no key, and the app starts',
    () async {
      final store = ApiKeyStore.portal(_BrokenStorage());
      await store.load();
      expect(store.key, isNull);
    },
  );
}
