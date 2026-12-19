import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/slow_loading.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  test('off at first, then kept for the next start', () async {
    expect(await SlowLoading.stored(), isFalse);
    final container = ProviderContainer.test();
    expect(container.read(slowLoadingProvider), isFalse);
    await container.read(slowLoadingProvider.notifier).change(on: true);
    expect(container.read(slowLoadingProvider), isTrue);
    expect(await SlowLoading.stored(), isTrue);
  });

  test('a storage that refuses: on until the app closes', () async {
    SharedPreferencesAsyncPlatform.instance = _FullStorage();
    final container = ProviderContainer.test();
    await container.read(slowLoadingProvider.notifier).change(on: true);
    expect(container.read(slowLoadingProvider), isTrue);
    expect(await SlowLoading.stored(), isFalse);
  });
}

base class _FullStorage extends InMemorySharedPreferencesAsync {
  _FullStorage() : super.empty();

  @override
  Future<bool> setBool(
    String key,
    bool value,
    SharedPreferencesOptions options,
  ) => throw PlatformException(code: 'full');
}
