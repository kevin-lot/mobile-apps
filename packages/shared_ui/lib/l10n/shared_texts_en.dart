// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'shared_texts.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class SharedTextsEn extends SharedTexts {
  SharedTextsEn([String locale = 'en']) : super(locale);

  @override
  String browserFailed({required String address}) {
    return 'Can’t open the browser. The address: $address';
  }

  @override
  String get cancel => 'Cancel';

  @override
  String get hide => 'Hide';

  @override
  String get keyGet => 'Get the key';

  @override
  String get keyGives => 'What it gives';

  @override
  String keyRemoved({required String service}) {
    return 'Key of $service removed.';
  }

  @override
  String keyRemoveQuestion({required String service}) {
    return 'Remove the key of $service?';
  }

  @override
  String keySaved({required String service}) {
    return 'Key of $service saved.';
  }

  @override
  String get language => 'Language';

  @override
  String get openWebsite => 'Open the website';

  @override
  String get phoneLanguage => 'Language of the phone';

  @override
  String get remove => 'Remove';

  @override
  String get save => 'Save';

  @override
  String get settings => 'Settings';

  @override
  String get show => 'Show';

  @override
  String get sources => 'Sources';

  @override
  String get tryAgain => 'Try again';

  @override
  String get updating => 'Updating';
}
