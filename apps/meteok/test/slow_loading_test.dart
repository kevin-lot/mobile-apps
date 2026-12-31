import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/slow_loading.dart';
import 'package:shared_storage/settings.dart';

class _FullSettings extends MemorySettings {
  @override
  Future<void> setBool(
    SettingKey key,
    bool value,
  ) {
    throw PlatformException(code: 'full');
  }
}

void main() {
  ProviderContainer containerWith(Settings settings) {
    return ProviderContainer.test(overrides: [slowLoadingProvider.overrideWith(() => SlowLoading(settings))]);
  }

  test(
    'off at first, then kept for the next start',
    () async {
      final settings = MemorySettings();
      expect(
        await SlowLoading.stored(settings),
        isFalse,
      );
      final container = containerWith(settings);
      expect(
        container.read(slowLoadingProvider),
        isFalse,
      );
      await container.read(slowLoadingProvider.notifier).change(on: true);
      expect(
        container.read(slowLoadingProvider),
        isTrue,
      );
      expect(
        await SlowLoading.stored(settings),
        isTrue,
      );
    },
  );

  test(
    'a storage that refuses: on until the app closes',
    () async {
      final settings = _FullSettings();
      final container = containerWith(settings);
      await container.read(slowLoadingProvider.notifier).change(on: true);
      expect(
        container.read(slowLoadingProvider),
        isTrue,
      );
      expect(
        await SlowLoading.stored(settings),
        isFalse,
      );
    },
  );
}
