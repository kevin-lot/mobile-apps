import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/library/podcast_index_key.dart';
import 'package:shared_storage/secret_storage.dart';

/// A storage whose reads fail: its Keystore key lost (a restore).
class _BrokenStorage extends MemorySecretStorage {
  @override
  Future<String?> read(SecretName name) async {
    throw PlatformException(code: 'decrypt');
  }
}

void main() {
  test(
    'kept in the storage: read again at the next start',
    () async {
      final storage = MemorySecretStorage();
      var changes = 0;
      final store = PodcastIndexKeyStore(storage)..addListener(() => changes++);

      await store.save(apiKey: ' KEY ', apiSecret: 'secret\n');
      expect(store.credentials?.apiKey.value, 'KEY');
      expect(
        store.credentials?.apiSecret.value,
        'secret',
      );
      expect(changes, 1);

      final restarted = PodcastIndexKeyStore(storage);
      await restarted.load();
      expect(
        restarted.credentials?.apiKey.value,
        'KEY',
      );
      expect(
        restarted.credentials?.apiSecret.value,
        'secret',
      );
    },
  );

  test(
    'none at first; removed with clear, or by saving blanks',
    () async {
      final storage = MemorySecretStorage();
      final store = PodcastIndexKeyStore(storage);
      await store.load();
      expect(store.credentials, isNull);

      await store.save(apiKey: 'KEY', apiSecret: 'secret');
      await store.clear();
      expect(store.credentials, isNull);
      expect(storage.values, isEmpty);

      await store.save(apiKey: 'KEY', apiSecret: 'secret');
      await store.save(apiKey: 'KEY', apiSecret: '  ');
      expect(store.credentials, isNull);
      expect(storage.values, isEmpty);
    },
  );

  test(
    'a log never shows the key and the secret',
    () async {
      final store = PodcastIndexKeyStore(MemorySecretStorage());
      await store.save(apiKey: 'KEY', apiSecret: 'secret');
      expect(
        '${store.credentials?.apiKey}',
        'PodcastIndexKey(hidden)',
      );
      expect(
        '${store.credentials?.apiSecret}',
        'PodcastIndexSecret(hidden)',
      );
    },
  );

  test(
    'a storage that cannot be read counts as no key',
    () async {
      final store = PodcastIndexKeyStore(_BrokenStorage());
      await store.load();
      expect(store.credentials, isNull);
    },
  );
}
