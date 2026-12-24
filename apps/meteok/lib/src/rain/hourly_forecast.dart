/// The rain and the temperatures of the next 48 hours at one place.
library;

import 'dart:math' as math;

import 'rain_forecast.dart';

/// The degrees of a temperature, in °C.
extension type const Celsius(double value) {}

/// A temperature at its time.
extension type const Temperature._(({DateTime time, Celsius value}) _value) {
  const Temperature({required DateTime time, required Celsius value})
    : this._((time: time, value: value));

  DateTime get time => _value.time;

  Celsius get value => _value.value;
}

/// The lowest and the highest temperature of a period.
extension type const TemperatureRange._(
  ({Celsius highest, Celsius lowest}) _value,
) {
  const TemperatureRange({required Celsius highest, required Celsius lowest})
    : this._((highest: highest, lowest: lowest));

  Celsius get highest => _value.highest;

  Celsius get lowest => _value.lowest;
}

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

  /// Null when the source does not give the temperatures.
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

/// The forecast of the next days at a place.
class HourlyForecast {
  const HourlyForecast({
    required this.steps,
    required this.temperatures,
    required this.updated,
  });

  /// One step for each hour. An hour with no rain value has no step.
  final List<RainStep> steps;

  final List<Temperature> temperatures;

  final DateTime updated;

  /// The forecast of [period] at [now].
  DayForecast day(RainPeriod period, DateTime now) {
    final start = period.start(now);
    final end = start.add(RainPeriod.length);
    final degrees = [
      for (final Temperature(:value) in temperaturesOf(period, now))
        value.value,
    ];
    return DayForecast(
      end: end,
      range: degrees.isEmpty
          ? null
          : TemperatureRange(
              highest: Celsius(degrees.reduce(math.max)),
              lowest: Celsius(degrees.reduce(math.min)),
            ),
      start: start,
      steps: [
        for (final step in steps)
          if (!step.start.isBefore(start) && step.start.isBefore(end)) step,
      ],
    );
  }

  /// The temperatures of [period] at [now], with the ones at its two ends.
  List<Temperature> temperaturesOf(RainPeriod period, DateTime now) {
    final start = period.start(now);
    final end = start.add(RainPeriod.length);
    return [
      for (final step in temperatures)
        if (!step.time.isBefore(start) && !step.time.isAfter(end)) step,
    ];
  }

  /// This forecast with the rain of [minutes] in their hours. The source makes
  /// the two apart: if not, an hour can be dry here and wet in the next hour.
  HourlyForecast withMinutes(List<RainStep> minutes) => HourlyForecast(
    steps: [for (final step in steps) _withMinutes(step, minutes)],
    temperatures: temperatures,
    updated: updated,
  );

  RainStep _withMinutes(RainStep hour, List<RainStep> minutes) {
    final inside = [
      for (final minute in minutes)
        if (minute.end.isAfter(hour.start) && minute.start.isBefore(hour.end))
          minute,
    ];
    if (inside.isEmpty) return hour;
    // The minutes stop in the hour: its end is only in this forecast.
    final known = inside.last.end.isBefore(hour.end)
        ? hour.level
        : RainLevel.dry;
    return RainStep(
      end: hour.end,
      // The strongest one, as in the graph of the next hour.
      level: inside.fold(known, (level, step) => level.stronger(step.level)),
      start: hour.start,
    );
  }
}

/// The level of [rain]: the limits of the American
/// Meteorological Society. Less than 0.1 mm does not wet the ground.
RainLevel rainLevelOf(RainRate rain) => switch (rain.value) {
  < 0.1 => RainLevel.dry,
  <= 2.5 => RainLevel.light,
  <= 7.6 => RainLevel.moderate,
  _ => RainLevel.heavy,
};
