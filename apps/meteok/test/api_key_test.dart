import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/api_key.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  test(
    'a key is kept without its spaces, and read at the next start',
    () async {
      final store = ApiKeyStore.portal();
      await store.save('  a-key \n');
      expect(store.key?.value, 'a-key');

      final next = ApiKeyStore.portal();
      await next.load();
      expect(next.key?.value, 'a-key');
    },
  );

  test('a key never shows its value', () {
    expect('${ApiKey.of('a-secret')}', isNot(contains('a-secret')));
  });

  test('a key has only what a header accepts', () {
    expect(ApiKey.of(' a-\u200bkey\u00e9\n')?.value, 'a-key');
    expect(ApiKey.of(' \u00e9 '), isNull);
    expect(ApiKey.of('a-key'), ApiKey.of(' a-key '));
  });

  test('the key of an older version is read, and cleaned', () async {
    // The name in the storage does not change: the user would lose the key.
    await SharedPreferencesAsync().setString(
      'meteo_france_portal_key',
      ' a-\u200bkey\n',
    );
    final store = ApiKeyStore.portal();
    await store.load();
    expect(store.key?.value, 'a-key');
  });

  test('each source has its own key', () async {
    await ApiKeyStore.portal().save('a-portal-key');
    final rainbow = ApiKeyStore.rainbow();
    await rainbow.load();
    expect(rainbow.key, isNull);
    await rainbow.save('a-rainbow-key');
    final portal = ApiKeyStore.portal();
    await portal.load();
    expect(portal.key?.value, 'a-portal-key');
  });

  test('an empty key, or Remove, forgets the key', () async {
    final store = ApiKeyStore.portal();
    await store.save('a-key');
    await store.save('  ');
    expect(store.key, isNull);
    await store.save('a-key');
    await store.remove();
    expect(store.key, isNull);

    final next = ApiKeyStore.portal();
    await next.load();
    expect(next.key, isNull);
  });

  test('the listeners know each change', () async {
    final store = ApiKeyStore.portal();
    var changes = 0;
    store.addListener(() => changes++);
    await store.save('a-key');
    await store.remove();
    expect(changes, 2);
  });

  test('the storage does not answer: no key, and the app starts', () async {
    SharedPreferencesAsyncPlatform.instance = _BrokenPreferences();
    final store = ApiKeyStore.portal();
    await store.load();
    expect(store.key, isNull);
  });
}

base class _BrokenPreferences extends InMemorySharedPreferencesAsync {
  _BrokenPreferences() : super.empty();

  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) =>
      throw PlatformException(code: 'damaged');
}
