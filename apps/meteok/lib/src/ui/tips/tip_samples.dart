/// The places and the forecasts of the tips: they come from no source.
library;

import '../../place.dart';
import '../../place_name.dart';
import '../../rain/hourly_forecast.dart';
import '../../rain/rain_forecast.dart';
import '../../saved_places.dart';
import '../texts.dart';

/// The town of the small phone.
const sampleTown = 'Nantes';

/// The time on the small phone.
final sampleNow = DateTime(2027, 1, 1, 14);

/// The words of the samples, in the language of the app.
extension TipSamples on MeteokTexts {
  List<SavedPlace> get samplePlaces {
    return [
      _place(
        sampleHome,
        latitude: 45.76,
        town: 'Lyon',
      ),
      _place(
        sampleWork,
        latitude: 45.19,
        town: 'Grenoble',
      ),
      _place(
        sampleHolidays,
        latitude: 43.48,
        town: 'Biarritz',
      ),
    ];
  }

  SavedPlace _place(
    String name, {
    required double latitude,
    required String town,
  }) {
    return SavedPlace(
      name: PlaceName(name),
      place: Place(
        latitude: Latitude(latitude),
        longitude: Longitude(0),
      ),
      town: TownName(town),
    );
  }
}

/// 48 hours with a rain in the first day and one in the second day.
HourlyForecast sampleHours() {
  return HourlyForecast(
    steps: [
      for (var hour = 0; hour < 48; hour++)
        RainStep(
          end: sampleNow.add(Duration(hours: hour + 1)),
          level: switch (hour) {
            5 || 8 || 33 => .light,
            6 || 7 || 34 || 35 => .moderate,
            _ => .dry,
          },
          start: sampleNow.add(Duration(hours: hour)),
        ),
    ],
    temperatures: [
      for (var hour = 0; hour <= 48; hour++)
        Temperature(
          time: sampleNow.add(Duration(hours: hour)),
          value: Celsius(4 + ((hour % 24) - 12).abs() / 2),
        ),
    ],
    updated: sampleNow,
  );
}

/// The next hour, with the level of each 5 minutes.
RainForecast sampleRain({
  required List<RainLevel> levels,
  required DateTime updated,
}) {
  return RainForecast(
    steps: [
      for (final (minute, level) in [for (final level in levels) ...List.filled(5, level)].indexed)
        RainStep(
          end: sampleNow.add(Duration(minutes: minute + 1)),
          level: level,
          start: sampleNow.add(Duration(minutes: minute)),
        ),
    ],
    updated: updated,
  );
}

/// The temperatures of the next hour.
List<Temperature> sampleTemperatures() {
  return [
    for (final (quarter, degrees) in const [9.0, 9.4, 10.1, 10.6, 11.2].indexed)
      Temperature(
        time: sampleNow.add(Duration(minutes: 15 * quarter)),
        value: Celsius(degrees),
      ),
  ];
}
