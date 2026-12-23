import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_storage/settings.dart';

void main() {
  group('SharedPreferencesSettings', () {
    setUp(
      () => SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty(),
    );

    test('replaceAll removes the old choices and keeps each type', () async {
      final settings = SharedPreferencesSettings();
      await settings.setString('old', 'gone');

      // As JSON gives them back: a list of strings is a List<dynamic>.
      await settings.replaceAll({
        'flag': true,
        'list': <dynamic>['a', 'b'],
        'number': 2,
        'ratio': 1.5,
        'text': 'x',
      });

      expect(await settings.getAll(), {
        'flag': true,
        'list': ['a', 'b'],
        'number': 2,
        'ratio': 1.5,
        'text': 'x',
      });
    });
  });

  group('MemorySettings', () {
    test('replaceAll removes the old choices', () async {
      final settings = MemorySettings();
      await settings.setBool('old', true);
      await settings.replaceAll({'text': 'x'});
      expect(await settings.getAll(), {'text': 'x'});
    });
  });
}
