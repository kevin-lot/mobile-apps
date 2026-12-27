/// The language of the app: the one of the phone, or a choice of the user that
/// Android keeps (design/decision/0013-languages.md).
library;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;

/// A language that the texts of the apps have.
enum AppLanguage {
  english(code: 'en', label: 'English'),
  french(code: 'fr', label: 'Français');

  const AppLanguage({required this.code, required this.label});

  /// The languages that the user can get. French comes here when its texts are
  /// translated: until then, they are the English ones.
  static const offered = [english];

  static const _channel = MethodChannel('shared_language');

  /// The [offered] ones, for the app. The first one is for a phone in another
  /// language.
  static final locales = [for (final language in offered) language.locale];

  /// The code of the language, as Android writes it.
  final String code;

  /// Its name in its own language: the user finds it in each language.
  final String label;

  Locale get locale => Locale(code);

  /// Changes the language of the app at once. Null: the one of the phone.
  static Future<void> choose(AppLanguage? language) =>
      _channel.invokeMethod<void>('choose', language?.code);

  /// The choice of the user. Null: the language of the phone.
  static Future<AppLanguage?> chosen() async {
    final code = await _channel.invokeMethod<String>('chosen');
    return values.where((language) => language.code == code).firstOrNull;
  }
}
