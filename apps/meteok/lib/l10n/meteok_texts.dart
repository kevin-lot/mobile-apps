import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'meteok_texts_en.dart';
import 'meteok_texts_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of MeteokTexts
/// returned by `MeteokTexts.of(context)`.
///
/// Applications need to include `MeteokTexts.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/meteok_texts.dart';
///
/// return MaterialApp(
///   localizationsDelegates: MeteokTexts.localizationsDelegates,
///   supportedLocales: MeteokTexts.supportedLocales,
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
/// be consistent with the languages listed in the MeteokTexts.supportedLocales
/// property.
abstract class MeteokTexts {
  MeteokTexts(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static MeteokTexts of(BuildContext context) {
    return Localizations.of<MeteokTexts>(context, MeteokTexts)!;
  }

  static const LocalizationsDelegate<MeteokTexts> delegate =
      _MeteokTextsDelegate();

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

  /// No description provided for @addPlace.
  ///
  /// In en, this message translates to:
  /// **'Add a place'**
  String get addPlace;

  /// No description provided for @allowAccess.
  ///
  /// In en, this message translates to:
  /// **'Allow access'**
  String get allowAccess;

  /// No description provided for @apiKeys.
  ///
  /// In en, this message translates to:
  /// **'API keys'**
  String get apiKeys;

  /// No description provided for @aromePiRefused.
  ///
  /// In en, this message translates to:
  /// **'Météo-France refused the API key for AROME-PI.'**
  String get aromePiRefused;

  /// No description provided for @aromeRefused.
  ///
  /// In en, this message translates to:
  /// **'Météo-France refused the API key for AROME.'**
  String get aromeRefused;

  /// No description provided for @changePlace.
  ///
  /// In en, this message translates to:
  /// **'Change the place'**
  String get changePlace;

  /// No description provided for @choosePlace.
  ///
  /// In en, this message translates to:
  /// **'Choose a place'**
  String get choosePlace;

  /// A short day, then the time: "Sun 10:00".
  ///
  /// In en, this message translates to:
  /// **'{day} {time}'**
  String dayTime({required DateTime day, required String time});

  /// No description provided for @degrees.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 degree} other{{count} degrees}}'**
  String degrees({required int count});

  /// For a screen reader.
  ///
  /// In en, this message translates to:
  /// **'from {lowest} to {highest} degrees'**
  String degreesRange({required int highest, required int lowest});

  /// No description provided for @department.
  ///
  /// In en, this message translates to:
  /// **'Department {code}'**
  String department({required String code});

  /// No description provided for @dry.
  ///
  /// In en, this message translates to:
  /// **'dry'**
  String get dry;

  /// Under the field of a name: an empty field gives the name of the town.
  ///
  /// In en, this message translates to:
  /// **'Empty: {town}'**
  String emptyName({required String town});

  /// No description provided for @enterKey.
  ///
  /// In en, this message translates to:
  /// **'Enter the key'**
  String get enterKey;

  /// No description provided for @enterKeyForForecast.
  ///
  /// In en, this message translates to:
  /// **'Enter the {source} API key to see the forecast.'**
  String enterKeyForForecast({required String source});

  /// No description provided for @enterKeyForRainMap.
  ///
  /// In en, this message translates to:
  /// **'Enter the Météo-France API key to see the rain on the map.'**
  String get enterKeyForRainMap;

  /// No description provided for @enterKeyForTemperature.
  ///
  /// In en, this message translates to:
  /// **'Enter the Météo-France API key to see the temperature.'**
  String get enterKeyForTemperature;

  /// No description provided for @freeRequestsUsed.
  ///
  /// In en, this message translates to:
  /// **'The free requests are used for now. Try again later.'**
  String get freeRequestsUsed;

  /// No description provided for @heavyRain.
  ///
  /// In en, this message translates to:
  /// **'heavy rain'**
  String get heavyRain;

  /// No description provided for @here.
  ///
  /// In en, this message translates to:
  /// **'Here'**
  String get here;

  /// No description provided for @keyNotSet.
  ///
  /// In en, this message translates to:
  /// **'{source}: not set'**
  String keyNotSet({required String source});

  /// No description provided for @keyRefused.
  ///
  /// In en, this message translates to:
  /// **'{source} refused the API key.'**
  String keyRefused({required String source});

  /// No description provided for @keySet.
  ///
  /// In en, this message translates to:
  /// **'{source}: set'**
  String keySet({required String source});

  /// No description provided for @keysExplanation.
  ///
  /// In en, this message translates to:
  /// **'Meteok reads the weather with your own free keys. They stay on this phone, encrypted.'**
  String get keysExplanation;

  /// A part of rainFrom.
  ///
  /// In en, this message translates to:
  /// **'{level} until {time}'**
  String levelUntil({required String level, required String time});

  /// No description provided for @lightRain.
  ///
  /// In en, this message translates to:
  /// **'light rain'**
  String get lightRain;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @locationNeeded.
  ///
  /// In en, this message translates to:
  /// **'Meteok needs your location to show the weather where you are.'**
  String get locationNeeded;

  /// No description provided for @locationOff.
  ///
  /// In en, this message translates to:
  /// **'The location of the phone is off. Turn it on.'**
  String get locationOff;

  /// No description provided for @moderateRain.
  ///
  /// In en, this message translates to:
  /// **'moderate rain'**
  String get moderateRain;

  /// No description provided for @nameOfTown.
  ///
  /// In en, this message translates to:
  /// **'Name of a town'**
  String get nameOfTown;

  /// No description provided for @noForecast.
  ///
  /// In en, this message translates to:
  /// **'Can\'t get the forecast. Check the connection, then try again.'**
  String get noForecast;

  /// No description provided for @noForecastYet.
  ///
  /// In en, this message translates to:
  /// **'No forecast yet'**
  String get noForecastYet;

  /// No description provided for @noPosition.
  ///
  /// In en, this message translates to:
  /// **'Can\'t find where you are. Go near a window, then try again.'**
  String get noPosition;

  /// No description provided for @noRain.
  ///
  /// In en, this message translates to:
  /// **'No rain'**
  String get noRain;

  /// No description provided for @noRainForecastHere.
  ///
  /// In en, this message translates to:
  /// **'Rainbow has no rain forecast here.'**
  String get noRainForecastHere;

  /// No description provided for @noRainForHours.
  ///
  /// In en, this message translates to:
  /// **'No rain for {hours} h'**
  String noRainForHours({required int hours});

  /// No description provided for @noRainForMinutes.
  ///
  /// In en, this message translates to:
  /// **'No rain for {minutes} min'**
  String noRainForMinutes({required int minutes});

  /// No description provided for @noSavedPlace.
  ///
  /// In en, this message translates to:
  /// **'No saved place yet. Add a place, then choose it with the place name at the top of each view.'**
  String get noSavedPlace;

  /// No description provided for @noTemperature.
  ///
  /// In en, this message translates to:
  /// **'No temperature for these hours.'**
  String get noTemperature;

  /// A part of rainFrom.
  ///
  /// In en, this message translates to:
  /// **'not known until {time}'**
  String notKnownUntil({required String time});

  /// No description provided for @noTown.
  ///
  /// In en, this message translates to:
  /// **'No town in France with this name.'**
  String get noTown;

  /// No description provided for @noTownSearch.
  ///
  /// In en, this message translates to:
  /// **'Can\'t search the towns. Check the connection, then try again.'**
  String get noTownSearch;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @placeName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get placeName;

  /// No description provided for @portalGiftNow.
  ///
  /// In en, this message translates to:
  /// **'Temperature now'**
  String get portalGiftNow;

  /// No description provided for @portalGiftNowText.
  ///
  /// In en, this message translates to:
  /// **'Each 15 minutes for one hour, from AROME-PI'**
  String get portalGiftNowText;

  /// No description provided for @portalGiftRain.
  ///
  /// In en, this message translates to:
  /// **'Rain maps'**
  String get portalGiftRain;

  /// No description provided for @portalGiftRainText.
  ///
  /// In en, this message translates to:
  /// **'+24 h and +48 h, from AROME'**
  String get portalGiftRainText;

  /// No description provided for @portalGiftTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature maps'**
  String get portalGiftTemperature;

  /// No description provided for @portalGiftTemperatureText.
  ///
  /// In en, this message translates to:
  /// **'Now from AROME-PI, +24 h and +48 h from AROME'**
  String get portalGiftTemperatureText;

  /// No description provided for @portalKey.
  ///
  /// In en, this message translates to:
  /// **'Météo-France key'**
  String get portalKey;

  /// No description provided for @portalLoss.
  ///
  /// In en, this message translates to:
  /// **'Meteok shows no rain on the maps of +24 h and +48 h, no temperature now and no temperature map, until you enter a key again.'**
  String get portalLoss;

  /// No description provided for @portalStepAccount.
  ///
  /// In en, this message translates to:
  /// **'Make an account'**
  String get portalStepAccount;

  /// No description provided for @portalStepKey.
  ///
  /// In en, this message translates to:
  /// **'Make one key, and paste it here'**
  String get portalStepKey;

  /// No description provided for @portalStepKeyText.
  ///
  /// In en, this message translates to:
  /// **'After the two subscriptions, so that it opens both'**
  String get portalStepKeyText;

  /// No description provided for @portalStepSubscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe to AROME and AROME-PI'**
  String get portalStepSubscribe;

  /// No description provided for @portalText.
  ///
  /// In en, this message translates to:
  /// **'One key for two forecasts: AROME for the next two days, AROME-PI for the next hour.'**
  String get portalText;

  /// No description provided for @rain.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get rain;

  /// No description provided for @rainbowGiftGraphs.
  ///
  /// In en, this message translates to:
  /// **'Rain graphs'**
  String get rainbowGiftGraphs;

  /// No description provided for @rainbowGiftGraphsText.
  ///
  /// In en, this message translates to:
  /// **'The next hour, +24 h and +48 h'**
  String get rainbowGiftGraphsText;

  /// No description provided for @rainbowGiftMap.
  ///
  /// In en, this message translates to:
  /// **'Rain map of now'**
  String get rainbowGiftMap;

  /// No description provided for @rainbowGiftMapText.
  ///
  /// In en, this message translates to:
  /// **'30 minutes before and after now'**
  String get rainbowGiftMapText;

  /// No description provided for @rainbowGiftTemperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature graphs'**
  String get rainbowGiftTemperature;

  /// No description provided for @rainbowGiftTemperatureText.
  ///
  /// In en, this message translates to:
  /// **'+24 h and +48 h, each hour'**
  String get rainbowGiftTemperatureText;

  /// No description provided for @rainbowKey.
  ///
  /// In en, this message translates to:
  /// **'Rainbow key'**
  String get rainbowKey;

  /// No description provided for @rainbowLoss.
  ///
  /// In en, this message translates to:
  /// **'Meteok shows no forecast until you enter a key again.'**
  String get rainbowLoss;

  /// No description provided for @rainbowStepAccount.
  ///
  /// In en, this message translates to:
  /// **'Make an account, with no bank card'**
  String get rainbowStepAccount;

  /// No description provided for @rainbowStepKey.
  ///
  /// In en, this message translates to:
  /// **'Copy the primary key, and paste it here'**
  String get rainbowStepKey;

  /// No description provided for @rainbowStepKeyText.
  ///
  /// In en, this message translates to:
  /// **'In API Keys, when the plan is active'**
  String get rainbowStepKeyText;

  /// No description provided for @rainbowStepPlan.
  ///
  /// In en, this message translates to:
  /// **'Start the free plan'**
  String get rainbowStepPlan;

  /// No description provided for @rainbowStepPlanText.
  ///
  /// In en, this message translates to:
  /// **'In Subscriptions'**
  String get rainbowStepPlanText;

  /// No description provided for @rainbowText.
  ///
  /// In en, this message translates to:
  /// **'The main source. Without this key, there is no forecast.'**
  String get rainbowText;

  /// No description provided for @rainForMinutes.
  ///
  /// In en, this message translates to:
  /// **'Rain for {minutes} min'**
  String rainForMinutes({required int minutes});

  /// For a screen reader. The parts are levelUntil and notKnownUntil, with commas.
  ///
  /// In en, this message translates to:
  /// **'From {time}: {parts}'**
  String rainFrom({required String parts, required String time});

  /// No description provided for @rainInHours.
  ///
  /// In en, this message translates to:
  /// **'Rain in {hours} h'**
  String rainInHours({required int hours});

  /// No description provided for @rainInMinutes.
  ///
  /// In en, this message translates to:
  /// **'Rain in {minutes} min'**
  String rainInMinutes({required int minutes});

  /// No description provided for @rainMapIn12Hours.
  ///
  /// In en, this message translates to:
  /// **'Map of the rain in 12 hours'**
  String get rainMapIn12Hours;

  /// No description provided for @rainMapIn36Hours.
  ///
  /// In en, this message translates to:
  /// **'Map of the rain in 36 hours'**
  String get rainMapIn36Hours;

  /// No description provided for @rainMapNow.
  ///
  /// In en, this message translates to:
  /// **'Map of the rain around you'**
  String get rainMapNow;

  /// No description provided for @rainMapUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The rain on the map is not available now.'**
  String get rainMapUnavailable;

  /// No description provided for @rainStopsInMinutes.
  ///
  /// In en, this message translates to:
  /// **'Rain stops in {minutes} min'**
  String rainStopsInMinutes({required int minutes});

  /// No description provided for @rainThisHour.
  ///
  /// In en, this message translates to:
  /// **'Rain this hour'**
  String get rainThisHour;

  /// A rate of rain under 1 mm/h, with one decimal.
  ///
  /// In en, this message translates to:
  /// **'{rate}'**
  String rate({required double rate});

  /// No description provided for @renamePlace.
  ///
  /// In en, this message translates to:
  /// **'Rename the place'**
  String get renamePlace;

  /// No description provided for @savedPlaces.
  ///
  /// In en, this message translates to:
  /// **'Saved places'**
  String get savedPlaces;

  /// No description provided for @savedPlacesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None: the forecasts are where the phone is} =1{1 place} other{{count} places}}'**
  String savedPlacesCount({required int count});

  /// No description provided for @sectionDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get sectionDisplay;

  /// No description provided for @sectionOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get sectionOnline;

  /// No description provided for @sectionPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get sectionPlaces;

  /// No description provided for @slowLoading.
  ///
  /// In en, this message translates to:
  /// **'Slow loading'**
  String get slowLoading;

  /// No description provided for @slowLoadingText.
  ///
  /// In en, this message translates to:
  /// **'Each loading animation stays at least {seconds} seconds'**
  String slowLoadingText({required int seconds});

  /// No description provided for @someHoursMissing.
  ///
  /// In en, this message translates to:
  /// **'Some hours are missing'**
  String get someHoursMissing;

  /// No description provided for @sourceBaseMap.
  ///
  /// In en, this message translates to:
  /// **'Map: Plan IGN, cartes.gouv.fr'**
  String get sourceBaseMap;

  /// No description provided for @sourceMaps.
  ///
  /// In en, this message translates to:
  /// **'Maps of +24 h and +48 h, temperature: Météo-France, meteofrance.fr'**
  String get sourceMaps;

  /// No description provided for @sourceOpenStreetMap.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap contributors, openstreetmap.org/copyright'**
  String get sourceOpenStreetMap;

  /// No description provided for @sourcePlaceNames.
  ///
  /// In en, this message translates to:
  /// **'Names of the places: geo.api.gouv.fr'**
  String get sourcePlaceNames;

  /// No description provided for @sourceRainbow.
  ///
  /// In en, this message translates to:
  /// **'Powered by Rainbow.ai, rainbow.ai'**
  String get sourceRainbow;

  /// No description provided for @temperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get temperature;

  /// No description provided for @temperatureMapIn12Hours.
  ///
  /// In en, this message translates to:
  /// **'Map of the temperature in 12 hours'**
  String get temperatureMapIn12Hours;

  /// No description provided for @temperatureMapIn36Hours.
  ///
  /// In en, this message translates to:
  /// **'Map of the temperature in 36 hours'**
  String get temperatureMapIn36Hours;

  /// No description provided for @temperatureMapNow.
  ///
  /// In en, this message translates to:
  /// **'Map of the temperature around you'**
  String get temperatureMapNow;

  /// The headline of a day: "3° to 9°".
  ///
  /// In en, this message translates to:
  /// **'{lowest} to {highest}'**
  String temperatureRange({required String highest, required String lowest});

  /// No description provided for @temperatureUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The temperature is not available now.'**
  String get temperatureUnavailable;

  /// For a screen reader, after the headline.
  ///
  /// In en, this message translates to:
  /// **'at {time}'**
  String timeAt({required String time});

  /// For a screen reader, after the headline.
  ///
  /// In en, this message translates to:
  /// **'until {time}'**
  String timeUntil({required String time});

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @updated.
  ///
  /// In en, this message translates to:
  /// **'Updated {time}'**
  String updated({required String time});

  /// No description provided for @updating.
  ///
  /// In en, this message translates to:
  /// **'Updating'**
  String get updating;

  /// No description provided for @viewNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get viewNow;

  /// No description provided for @viewPlus24.
  ///
  /// In en, this message translates to:
  /// **'+24 h'**
  String get viewPlus24;

  /// No description provided for @viewPlus48.
  ///
  /// In en, this message translates to:
  /// **'+48 h'**
  String get viewPlus48;

  /// No description provided for @weatherOfSavedPlace.
  ///
  /// In en, this message translates to:
  /// **'Or see the weather of a saved place.'**
  String get weatherOfSavedPlace;

  /// No description provided for @wherePhoneIs.
  ///
  /// In en, this message translates to:
  /// **'Where the phone is'**
  String get wherePhoneIs;
}

class _MeteokTextsDelegate extends LocalizationsDelegate<MeteokTexts> {
  const _MeteokTextsDelegate();

  @override
  Future<MeteokTexts> load(Locale locale) {
    return SynchronousFuture<MeteokTexts>(lookupMeteokTexts(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_MeteokTextsDelegate old) => false;
}

MeteokTexts lookupMeteokTexts(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return MeteokTextsEn();
    case 'fr':
      return MeteokTextsFr();
  }

  throw FlutterError(
    'MeteokTexts.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
