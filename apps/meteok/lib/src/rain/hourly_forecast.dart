/// The rain and the temperatures of the next 48 hours at one place.
library;

import 'dart:math' as math;

import 'rain_forecast.dart';

/// A temperature in °C, at its time.
typedef Temperature = ({DateTime time, double value});

/// The lowest and the highest temperature of a period, in °C.
typedef TemperatureRange = ({double highest, double lowest});

/// The level of [rain] mm in one hour: the limits of the American
/// Meteorological Society.
RainLevel rainLevelOf(double rain) => switch (rain) {
  <= 0 => RainLevel.dry,
  <= 2.5 => RainLevel.light,
  <= 7.6 => RainLevel.moderate,
  _ => RainLevel.heavy,
};

/// The two periods of 24 hours of the app. The first one starts at the hour
/// of now: a period always has its 24 hours, also in the evening.
enum RainPeriod {
  plus24,
  plus48;

  static const length = Duration(hours: 24);

  /// 12 hours after [start]: the time of the map.
  DateTime middle(DateTime now) => start(now).add(length ~/ 2);

  DateTime start(DateTime now) {
    final utc = now.toUtc();
    return DateTime.utc(
      utc.year,
      utc.month,
      utc.day,
      utc.hour,
    ).add(length * index);
  }
}

/// The forecast of a [RainPeriod], from [start] to [end].
class DayForecast {
  const DayForecast({
    required this.end,
    required this.start,
    required this.steps,
    this.range,
  });

  final DateTime end;

  /// Null when Météo-France does not give the temperatures.
  final TemperatureRange? range;

  final DateTime start;

  /// The steps of the period, in the order of time.
  final List<RainStep> steps;

  /// Each hour has its rain: the period can be dry. If not, the rain of some
  /// hours is not known.
  bool get complete {
    var known = start;
    for (final step in steps) {
      if (step.start.isAfter(known)) return false;
      known = step.end;
    }
    return !known.isBefore(end);
  }

  /// The strongest level of the period.
  RainLevel get level =>
      steps.fold(RainLevel.dry, (level, step) => level.stronger(step.level));
}

/// The forecast of Météo-France for the next days at [place].
class HourlyForecast {
  const HourlyForecast({
    required this.place,
    required this.steps,
    required this.temperatures,
    required this.updated,
  });

  final String place;

  /// One step for each hour, then for 3 hours after 1 or 2 days. An hour
  /// with no rain value has no step.
  final List<RainStep> steps;

  final List<Temperature> temperatures;

  final DateTime updated;

  /// The forecast of [period] at [now].
  DayForecast day(RainPeriod period, DateTime now) {
    final start = period.start(now);
    final end = start.add(RainPeriod.length);
    final degrees = [
      for (final (:time, :value) in temperatures)
        if (!time.isBefore(start) && !time.isAfter(end)) value,
    ];
    return DayForecast(
      end: end,
      range: degrees.isEmpty
          ? null
          : (
              highest: degrees.reduce(math.max),
              lowest: degrees.reduce(math.min),
            ),
      start: start,
      steps: [
        for (final step in steps)
          if (step.end.isAfter(start) && step.start.isBefore(end))
            RainStep(
              end: step.end.isAfter(end) ? end : step.end,
              level: step.level,
              start: step.start.isBefore(start) ? start : step.start,
            ),
      ],
    );
  }
}
