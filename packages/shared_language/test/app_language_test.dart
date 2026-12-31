import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_language/app_language.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// The code that Android keeps. Null: the language of the phone.
  Object? kept;

  setUp(() {
    kept = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('shared_language'),
      (
        call,
      ) async {
        if (call.method == 'choose') kept = call.arguments;
        return kept;
      },
    );
  });

  test(
    'no choice: the language of the phone',
    () async {
      expect(await AppLanguage.chosen(), isNull);
    },
  );

  test(
    'Android keeps the choice, and forgets it',
    () async {
      await AppLanguage.choose(.french);
      expect(kept, 'fr');
      expect(
        await AppLanguage.chosen(),
        AppLanguage.french,
      );
      await AppLanguage.choose(null);
      expect(await AppLanguage.chosen(), isNull);
    },
  );

  test(
    'a language that the apps do not have: no choice',
    () async {
      kept = 'de';
      expect(await AppLanguage.chosen(), isNull);
    },
  );

  test(
    'a phone in another language gets English',
    () {
      expect(
        AppLanguage.locales.first,
        const Locale('en'),
      );
    },
  );

  test(
    'Android has the same languages',
    () {
      final list = File('android/src/main/res/xml/app_languages.xml').readAsStringSync();
      expect(
        RegExp('android:name="(.+?)"').allMatches(list).map((name) => name[1]),
        AppLanguage.values.map((language) => language.code),
      );
    },
  );
}
