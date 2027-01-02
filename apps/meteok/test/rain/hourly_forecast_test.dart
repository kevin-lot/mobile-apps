import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/rain/rain_forecast.dart';
import 'package:meteok/src/rain/rainbow_client.dart';
import 'package:meteok/src/rain/source_failure.dart';
import 'package:shared_result/testing.dart';

import '../support/forecasts.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10, 21, 40);
  final start = DateTime.utc(2026, 12, 10, 21);

  test(
    'the levels follow the rain of one hour',
    () {
      expect(
        [
          0,
          0.09,
          0.1,
          2.5,
          2.6,
          7.6,
          7.7,
        ].map((mm) => rainLevelOf(RainRate(mm * 1.0))),
        [
          RainLevel.dry,
          RainLevel.dry,
          RainLevel.light,
          RainLevel.light,
          RainLevel.moderate,
          RainLevel.moderate,
          RainLevel.heavy,
        ],
      );
    },
  );

  test(
    'two periods of 24 hours, from the hour of now',
    () {
      // The API still gives 2 hours that passed.
      final forecast = valueOf(
        parseHours(
          hoursJson(
            [
              9,
              9,
              ...List.filled(24, 0),
              ...List.filled(24, 1),
              9,
            ],
            start: start.subtract(const Duration(hours: 2)),
          ),
        ),
      );
      final first = forecast.day(RainPeriod.plus24, now);
      expect(
        (first.hours.start, first.hours.end),
        (start, DateTime.utc(2026, 12, 11, 21)),
      );
      expect(first.steps, hasLength(24));
      expect(first.level, RainLevel.dry);
      expect(first.complete, isTrue);
      final second = forecast.day(RainPeriod.plus48, now);
      expect(
        (second.hours.start, second.hours.end),
        (first.hours.end, DateTime.utc(2026, 12, 12, 21)),
      );
      expect(second.steps, hasLength(24));
      expect(second.level, RainLevel.light);
      expect(
        RainPeriod.plus24.middle(now),
        DateTime.utc(2026, 12, 11, 9),
      );
      expect(
        RainPeriod.plus48.middle(now),
        DateTime.utc(2026, 12, 12, 9),
      );
    },
  );

  test(
    'a period starts at the hour of now, also on the hour',
    () {
      expect(RainPeriod.plus24.start(start), start);
      expect(
        RainPeriod.plus24.start(now.toLocal()),
        start,
        reason: 'The time zone does not count.',
      );
    },
  );

  test(
    'the temperatures of a period: its lowest and its highest',
    () {
      final forecast = valueOf(
        parseHours(
          hoursJson(
            List.filled(48, 0),
            start: start,
            temperatures: [5, 3.4, ...List.filled(22, 6), 9.6, 20, -2],
          ),
        ),
      );
      // 9.6 is at the limit of the two periods: in the two.
      expect(
        forecast.day(RainPeriod.plus24, now).range,
        (
          highest: 9.6,
          lowest: 3.4,
        ),
      );
      expect(
        forecast.day(RainPeriod.plus48, now).range,
        (
          highest: 20.0,
          lowest: -2.0,
        ),
      );
      final none = valueOf(parseHours(hoursJson([0], start: start)));
      expect(
        none.day(RainPeriod.plus24, now).range,
        isNull,
      );
    },
  );

  test(
    'an hour with no rain value: the period is not complete',
    () {
      DayForecast day(List<num?> rain) {
        return valueOf(
          parseHours(
            hoursJson(rain, start: start),
          ),
        ).day(RainPeriod.plus24, now);
      }

      expect(day(List.filled(24, 0)).complete, isTrue);
      expect(
        day([...List.filled(14, 0), null, ...List.filled(9, 0)]).complete,
        isFalse,
      );
      expect(
        day(List.filled(20, 0)).complete,
        isFalse,
      );
    },
  );

  test(
    'an unknown format is an error, not a dry day',
    () {
      for (final json in [
        {'type': 'Feature'},
        hoursJson([], start: start),
      ]) {
        expect(
          failureOf(parseHours(json)),
          isA<UnreadableAnswer>(),
        );
      }
    },
  );

  group(
    'with the minutes',
    () {
      RainStep minutes({
        required int from,
        required RainLevel level,
        required int to,
      }) {
        return RainStep(
          end: start.add(Duration(minutes: to)),
          level: level,
          start: start.add(Duration(minutes: from)),
        );
      }

      List<RainLevel> levels(
        List<num> hours,
        List<RainStep> minutes,
      ) {
        return [
          for (final step in valueOf(
            parseHours(
              hoursJson(hours, start: start),
            ),
          ).withMinutes(minutes).steps)
            step.level,
        ];
      }

      test(
        'their rain replaces the one of their hours, wet or dry',
        () {
          expect(
            levels(
              [0, 9, 0, 1],
              [
                minutes(
                  from: 40,
                  level: RainLevel.light,
                  to: 100,
                ),
                minutes(
                  from: 100,
                  level: RainLevel.moderate,
                  to: 105,
                ),
                minutes(from: 105, level: RainLevel.dry, to: 180),
              ],
            ),
            [RainLevel.light, RainLevel.moderate, RainLevel.dry, RainLevel.light],
          );
        },
      );

      test(
        'they stop in an hour: its end is in the hourly forecast',
        () {
          expect(
            levels(
              [0, 1],
              [minutes(from: 0, level: RainLevel.dry, to: 80)],
            ),
            [
              RainLevel.dry,
              RainLevel.light,
            ],
          );
        },
      );

      test(
        'none: the hours do not change',
        () {
          expect(
            levels([0, 1], const []),
            [RainLevel.dry, RainLevel.light],
          );
        },
      );
    },
  );
}
