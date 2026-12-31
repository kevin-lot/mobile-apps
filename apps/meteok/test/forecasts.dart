/// Rain forecasts for the tests, in the format of Rainbow.
library;

import 'package:meteok/src/rain/rain_forecast.dart';

/// The time of the first step of [minutesJson].
final firstStep = DateTime.utc(2026, 12, 10, 14, 30);

/// A forecast with [levels] for its steps: 6 of 5 min, then 10 min each.
RainForecast forecast(List<RainLevel> levels) {
  return RainForecast(
    steps: [
      for (final (i, level) in levels.indexed)
        RainStep(
          end: stepStart(i + 1),
          level: level,
          start: stepStart(i),
        ),
    ],
    updated: firstStep.subtract(const Duration(minutes: 15)),
  );
}

/// The JSON of the forecast of the next hours: one hour for each of [rain], in
/// mm, the first one from [start], with its temperature.
Map<String, Object?> hoursJson(
  List<num?> rain, {
  required DateTime start,
  List<num> temperatures = const [],
}) {
  return {
    'generatedAtTimestamp': _seconds(firstStep),
    'location': {'lat': 48.86, 'lon': 2.35},
    'timelines': {
      'daily': <Object?>[],
      'hourly': [
        for (final (i, value) in rain.indexed)
          {
            'precipitationAmount': value,
            'precipitationChance': 50,
            'precipitationType': 'rain',
            'startTimestamp': _seconds(start.add(Duration(hours: i))),
            'temperature': ?temperatures.elementAtOrNull(i),
          },
      ],
    },
  };
}

/// The JSON of the forecast of each minute, with the [rain] in mm/h of each
/// step, as [stepStart]. After them, 3 hours with the rain [later].
Map<String, Object?> minutesJson(
  List<num> rain, {
  num later = 0,
}) {
  return {
    'forecast': [
      for (final (i, value) in [...rain, ...List.filled(18, later)].indexed)
        for (var time = stepStart(i); time.isBefore(stepStart(i + 1)); time = time.add(const Duration(minutes: 1)))
          {
            'precipRate': value,
            'precipType': value == 0 ? 'no_precipitation' : 'rain',
            'timestampBegin': _seconds(time),
            'timestampEnd': _seconds(time.add(const Duration(minutes: 1))),
          },
    ],
    'latitude': 48.86,
    'longitude': 2.35,
    'summary': {'intensity': 'light'},
  };
}

/// The JSON of the time of the last data.
Map<String, Object?> snapshotJson(DateTime time) {
  return {
    'snapshot': _seconds(time),
  };
}

/// The start of step [i]: 6 steps of 5 minutes, then 10 minutes each.
DateTime stepStart(int i) {
  return firstStep.add(
    Duration(
      minutes: i <= 6 ? i * 5 : 30 + (i - 6) * 10,
    ),
  );
}

int _seconds(DateTime time) {
  return time.millisecondsSinceEpoch ~/ 1000;
}
