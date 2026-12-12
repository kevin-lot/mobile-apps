import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/rain/meteo_france_client.dart';
import 'package:meteok/src/rain/rain_forecast.dart';

import '../forecasts.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10, 21, 40);
  final start = DateTime.utc(2026, 12, 10, 21);

  test('the levels follow the rain of one hour', () {
    expect([0, 0.1, 2.5, 2.6, 7.6, 7.7].map((mm) => rainLevelOf(mm * 1.0)), [
      RainLevel.dry,
      RainLevel.light,
      RainLevel.light,
      RainLevel.moderate,
      RainLevel.moderate,
      RainLevel.heavy,
    ]);
  });

  test('two periods of 24 hours, from the hour of now', () {
    // The API still gives 2 hours that passed.
    final forecast = parseHours(
      hoursJson([
        9,
        9,
        ...List.filled(24, 0),
        ...List.filled(24, 1),
        9,
      ], start: start.subtract(const Duration(hours: 2))),
    );
    final first = forecast.day(RainPeriod.plus24, now);
    expect((first.start, first.end), (start, DateTime.utc(2026, 12, 11, 21)));
    expect(first.steps, hasLength(24));
    expect(first.level, RainLevel.dry);
    expect(first.complete, isTrue);
    final second = forecast.day(RainPeriod.plus48, now);
    expect(
      (second.start, second.end),
      (first.end, DateTime.utc(2026, 12, 12, 21)),
    );
    expect(second.steps, hasLength(24));
    expect(second.level, RainLevel.light);
    expect(RainPeriod.plus24.middle(now), DateTime.utc(2026, 12, 11, 9));
    expect(RainPeriod.plus48.middle(now), DateTime.utc(2026, 12, 12, 9));
  });

  test('a period starts at the hour of now, also on the hour', () {
    expect(RainPeriod.plus24.start(start), start);
    expect(
      RainPeriod.plus24.start(now.toLocal()),
      start,
      reason: 'The time zone does not count.',
    );
  });

  test('the temperatures of a period: its lowest and its highest', () {
    final forecast = parseHours(
      hoursJson(
        List.filled(48, 0),
        start: start,
        temperatures: [5, 3.4, ...List.filled(21, 6), 9.6, 20, -2],
      ),
    );
    // 9.6 is at the end of the period: in the two.
    expect(forecast.day(RainPeriod.plus24, now).range, (
      highest: 9.6,
      lowest: 3.4,
    ));
    expect(forecast.day(RainPeriod.plus48, now).range, (
      highest: 20.0,
      lowest: -2.0,
    ));
    final none = parseHours(hoursJson([0], start: start));
    expect(none.day(RainPeriod.plus24, now).range, isNull);
  });

  test('a step of 3 hours on the limit: each period has its part', () {
    final forecast = parseHours(
      hoursJson(
        [3],
        hours: 'rain_3h',
        start: start.add(const Duration(hours: 22)),
      ),
    );
    final json = forecast.steps.single;
    expect(json.length, const Duration(hours: 3));
    final later = forecast.day(
      RainPeriod.plus24,
      json.start.add(const Duration(hours: 1)),
    );
    expect(later.steps.single.length, const Duration(hours: 2));
    final before = forecast.day(
      RainPeriod.plus48,
      json.start.subtract(const Duration(hours: 47)),
    );
    expect(before.steps.single.length, const Duration(hours: 1));
    // 3 mm in 3 hours is 1 mm in one hour.
    expect(before.level, RainLevel.light);
  });

  test('an hour with no rain value: the period is not complete', () {
    DayForecast day(List<num?> rain) =>
        parseHours(hoursJson(rain, start: start)).day(RainPeriod.plus24, now);
    expect(day(List.filled(24, 0)).complete, isTrue);
    expect(
      day([...List.filled(14, 0), null, ...List.filled(9, 0)]).complete,
      isFalse,
    );
    expect(day(List.filled(20, 0)).complete, isFalse);
  });

  test('outside France, only sums of 6 hours: no forecast here', () {
    expect(
      () => parseHours(hoursJson([1, 2], hours: 'rain_6h', start: start)),
      throwsA(isA<NoRainForecastHere>()),
    );
  });

  test('an unknown format is an error, not a dry day', () {
    expect(() => parseHours({'type': 'Feature'}), throwsFormatException);
    expect(
      () => parseHours(hoursJson([], start: start)),
      throwsFormatException,
    );
  });
}
