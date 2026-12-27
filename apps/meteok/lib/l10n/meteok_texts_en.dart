// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'meteok_texts.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class MeteokTextsEn extends MeteokTexts {
  MeteokTextsEn([String locale = 'en']) : super(locale);

  @override
  String get addPlace => 'Add a place';

  @override
  String get allowAccess => 'Allow access';

  @override
  String get apiKeys => 'API keys';

  @override
  String get aromePiRefused => 'Météo-France refused the API key for AROME-PI.';

  @override
  String get aromeRefused => 'Météo-France refused the API key for AROME.';

  @override
  String get changePlace => 'Change the place';

  @override
  String get choosePlace => 'Choose a place';

  @override
  String dayTime({required DateTime day, required String time}) {
    final intl.DateFormat dayDateFormat = intl.DateFormat.E(localeName);
    final String dayString = dayDateFormat.format(day);

    return '$dayString $time';
  }

  @override
  String degrees({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count degrees',
      one: '1 degree',
    );
    return '$_temp0';
  }

  @override
  String degreesRange({required int highest, required int lowest}) {
    return 'from $lowest to $highest degrees';
  }

  @override
  String department({required String code}) {
    return 'Department $code';
  }

  @override
  String get dry => 'dry';

  @override
  String emptyName({required String town}) {
    return 'Empty: $town';
  }

  @override
  String get enterKey => 'Enter the key';

  @override
  String enterKeyForForecast({required String source}) {
    return 'Enter the $source API key to see the forecast.';
  }

  @override
  String get enterKeyForRainMap =>
      'Enter the Météo-France API key to see the rain on the map.';

  @override
  String get enterKeyForTemperature =>
      'Enter the Météo-France API key to see the temperature.';

  @override
  String get freeRequestsUsed =>
      'The free requests are used for now. Try again later.';

  @override
  String get heavyRain => 'heavy rain';

  @override
  String get here => 'Here';

  @override
  String keyNotSet({required String source}) {
    return '$source: not set';
  }

  @override
  String keyRefused({required String source}) {
    return '$source refused the API key.';
  }

  @override
  String keySet({required String source}) {
    return '$source: set';
  }

  @override
  String get keysExplanation =>
      'Meteok reads the weather with your own free keys. They stay on this phone, encrypted.';

  @override
  String levelUntil({required String level, required String time}) {
    return '$level until $time';
  }

  @override
  String get lightRain => 'light rain';

  @override
  String get loading => 'Loading';

  @override
  String get locationNeeded =>
      'Meteok needs your location to show the weather where you are.';

  @override
  String get locationOff => 'The location of the phone is off. Turn it on.';

  @override
  String get moderateRain => 'moderate rain';

  @override
  String get nameOfTown => 'Name of a town';

  @override
  String get noForecast =>
      'Can\'t get the forecast. Check the connection, then try again.';

  @override
  String get noForecastYet => 'No forecast yet';

  @override
  String get noPosition =>
      'Can\'t find where you are. Go near a window, then try again.';

  @override
  String get noRain => 'No rain';

  @override
  String get noRainForecastHere => 'Rainbow has no rain forecast here.';

  @override
  String noRainForHours({required int hours}) {
    return 'No rain for $hours h';
  }

  @override
  String noRainForMinutes({required int minutes}) {
    return 'No rain for $minutes min';
  }

  @override
  String get noSavedPlace =>
      'No saved place yet. Add a place, then choose it with the place name at the top of each view.';

  @override
  String get noTemperature => 'No temperature for these hours.';

  @override
  String notKnownUntil({required String time}) {
    return 'not known until $time';
  }

  @override
  String get noTown => 'No town in France with this name.';

  @override
  String get noTownSearch =>
      'Can\'t search the towns. Check the connection, then try again.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get placeName => 'Name';

  @override
  String get portalGiftNow => 'Temperature now';

  @override
  String get portalGiftNowText => 'Each 15 minutes for one hour, from AROME-PI';

  @override
  String get portalGiftRain => 'Rain maps';

  @override
  String get portalGiftRainText => '+24 h and +48 h, from AROME';

  @override
  String get portalGiftTemperature => 'Temperature maps';

  @override
  String get portalGiftTemperatureText =>
      'Now from AROME-PI, +24 h and +48 h from AROME';

  @override
  String get portalKey => 'Météo-France key';

  @override
  String get portalLoss =>
      'Meteok shows no rain on the maps of +24 h and +48 h, no temperature now and no temperature map, until you enter a key again.';

  @override
  String get portalStepAccount => 'Make an account';

  @override
  String get portalStepKey => 'Make one key, and paste it here';

  @override
  String get portalStepKeyText =>
      'After the two subscriptions, so that it opens both';

  @override
  String get portalStepSubscribe => 'Subscribe to AROME and AROME-PI';

  @override
  String get portalText =>
      'One key for two forecasts: AROME for the next two days, AROME-PI for the next hour.';

  @override
  String get rain => 'Rain';

  @override
  String get rainbowGiftGraphs => 'Rain graphs';

  @override
  String get rainbowGiftGraphsText => 'The next hour, +24 h and +48 h';

  @override
  String get rainbowGiftMap => 'Rain map of now';

  @override
  String get rainbowGiftMapText => '30 minutes before and after now';

  @override
  String get rainbowGiftTemperature => 'Temperature graphs';

  @override
  String get rainbowGiftTemperatureText => '+24 h and +48 h, each hour';

  @override
  String get rainbowKey => 'Rainbow key';

  @override
  String get rainbowLoss =>
      'Meteok shows no forecast until you enter a key again.';

  @override
  String get rainbowStepAccount => 'Make an account, with no bank card';

  @override
  String get rainbowStepKey => 'Copy the primary key, and paste it here';

  @override
  String get rainbowStepKeyText => 'In API Keys, when the plan is active';

  @override
  String get rainbowStepPlan => 'Start the free plan';

  @override
  String get rainbowStepPlanText => 'In Subscriptions';

  @override
  String get rainbowText =>
      'The main source. Without this key, there is no forecast.';

  @override
  String rainForMinutes({required int minutes}) {
    return 'Rain for $minutes min';
  }

  @override
  String rainFrom({required String parts, required String time}) {
    return 'From $time: $parts';
  }

  @override
  String rainInHours({required int hours}) {
    return 'Rain in $hours h';
  }

  @override
  String rainInMinutes({required int minutes}) {
    return 'Rain in $minutes min';
  }

  @override
  String get rainMapIn12Hours => 'Map of the rain in 12 hours';

  @override
  String get rainMapIn36Hours => 'Map of the rain in 36 hours';

  @override
  String get rainMapNow => 'Map of the rain around you';

  @override
  String get rainMapUnavailable => 'The rain on the map is not available now.';

  @override
  String rainStopsInMinutes({required int minutes}) {
    return 'Rain stops in $minutes min';
  }

  @override
  String get rainThisHour => 'Rain this hour';

  @override
  String rate({required double rate}) {
    final intl.NumberFormat rateNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String rateString = rateNumberFormat.format(rate);

    return '$rateString';
  }

  @override
  String get renamePlace => 'Rename the place';

  @override
  String get savedPlaces => 'Saved places';

  @override
  String savedPlacesCount({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
      zero: 'None: the forecasts are where the phone is',
    );
    return '$_temp0';
  }

  @override
  String get sectionDisplay => 'Display';

  @override
  String get sectionOnline => 'Online';

  @override
  String get sectionPlaces => 'Places';

  @override
  String get slowLoading => 'Slow loading';

  @override
  String slowLoadingText({required int seconds}) {
    return 'Each loading animation stays at least $seconds seconds';
  }

  @override
  String get someHoursMissing => 'Some hours are missing';

  @override
  String get sourceBaseMap => 'Map: Plan IGN, cartes.gouv.fr';

  @override
  String get sourceMaps =>
      'Maps of +24 h and +48 h, temperature: Météo-France, meteofrance.fr';

  @override
  String get sourceOpenStreetMap =>
      '© OpenStreetMap contributors, openstreetmap.org/copyright';

  @override
  String get sourcePlaceNames => 'Names of the places: geo.api.gouv.fr';

  @override
  String get sourceRainbow => 'Powered by Rainbow.ai, rainbow.ai';

  @override
  String get temperature => 'Temperature';

  @override
  String get temperatureMapIn12Hours => 'Map of the temperature in 12 hours';

  @override
  String get temperatureMapIn36Hours => 'Map of the temperature in 36 hours';

  @override
  String get temperatureMapNow => 'Map of the temperature around you';

  @override
  String temperatureRange({required String highest, required String lowest}) {
    return '$lowest to $highest';
  }

  @override
  String get temperatureUnavailable => 'The temperature is not available now.';

  @override
  String timeAt({required String time}) {
    return 'at $time';
  }

  @override
  String timeUntil({required String time}) {
    return 'until $time';
  }

  @override
  String get turnOn => 'Turn on';

  @override
  String updated({required String time}) {
    return 'Updated $time';
  }

  @override
  String get updating => 'Updating';

  @override
  String get viewNow => 'Now';

  @override
  String get viewPlus24 => '+24 h';

  @override
  String get viewPlus48 => '+48 h';

  @override
  String get weatherOfSavedPlace => 'Or see the weather of a saved place.';

  @override
  String get wherePhoneIs => 'Where the phone is';
}
