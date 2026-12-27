/// The choice of the language that Android keeps, in a test.
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers to the plugin of `shared_language` as Android does.
class FakeLanguageChoice {
  FakeLanguageChoice() {
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('shared_language'), (
          call,
        ) async {
          if (call.method == 'choose') code = call.arguments;
          return code;
        });
  }

  /// The code that Android keeps. Null: the language of the phone.
  Object? code;
}
