import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'shared_texts_en.dart';
import 'shared_texts_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of SharedTexts
/// returned by `SharedTexts.of(context)`.
///
/// Applications need to include `SharedTexts.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/shared_texts.dart';
///
/// return MaterialApp(
///   localizationsDelegates: SharedTexts.localizationsDelegates,
///   supportedLocales: SharedTexts.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the SharedTexts.supportedLocales
/// property.
abstract class SharedTexts {
  SharedTexts(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static SharedTexts of(BuildContext context) {
    return Localizations.of<SharedTexts>(context, SharedTexts)!;
  }

  static const LocalizationsDelegate<SharedTexts> delegate =
      _SharedTextsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @browserFailed.
  ///
  /// In en, this message translates to:
  /// **'Can’t open the browser. The address: {address}'**
  String browserFailed({required String address});

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @hide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hide;

  /// No description provided for @keyGet.
  ///
  /// In en, this message translates to:
  /// **'Get the key'**
  String get keyGet;

  /// No description provided for @keyGives.
  ///
  /// In en, this message translates to:
  /// **'What it gives'**
  String get keyGives;

  /// No description provided for @keyRemoved.
  ///
  /// In en, this message translates to:
  /// **'Key of {service} removed.'**
  String keyRemoved({required String service});

  /// No description provided for @keyRemoveQuestion.
  ///
  /// In en, this message translates to:
  /// **'Remove the key of {service}?'**
  String keyRemoveQuestion({required String service});

  /// No description provided for @keySaved.
  ///
  /// In en, this message translates to:
  /// **'Key of {service} saved.'**
  String keySaved({required String service});

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @openWebsite.
  ///
  /// In en, this message translates to:
  /// **'Open the website'**
  String get openWebsite;

  /// No description provided for @phoneLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language of the phone'**
  String get phoneLanguage;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get show;

  /// No description provided for @sources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get sources;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @updating.
  ///
  /// In en, this message translates to:
  /// **'Updating'**
  String get updating;
}

class _SharedTextsDelegate extends LocalizationsDelegate<SharedTexts> {
  const _SharedTextsDelegate();

  @override
  Future<SharedTexts> load(Locale locale) {
    return SynchronousFuture<SharedTexts>(lookupSharedTexts(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_SharedTextsDelegate old) => false;
}

SharedTexts lookupSharedTexts(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return SharedTextsEn();
    case 'fr':
      return SharedTextsFr();
  }

  throw FlutterError(
    'SharedTexts.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
