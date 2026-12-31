import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/rain/graph_hours.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';

void main() {
  final start = DateTime.utc(2026, 12, 10, 21);

  test(
    'the place of a time: from 0 at the start to 1 at the end',
    () {
      final hours = RainPeriod.plus24.hours(start);
      expect(
        hours.times.map(hours.placeOf),
        [0, 0.25, 0.5, 0.75, 1],
      );
      expect(
        hours.placeOf(start.add(const Duration(hours: 1))),
        moreOrLessEquals(1 / 24),
      );
    },
  );

  test(
    'a graph of one time only: at the left',
    () {
      final hours = GraphHours(end: start, start: start, times: [start]);
      expect(hours.placeOf(start), 0);
    },
  );

  test(
    'the two periods write the same hours, one day apart',
    () {
      List<DateTime> times(RainPeriod period) {
        return period.hours(start).times;
      }

      expect(
        times(RainPeriod.plus24),
        [
          for (var i = 0; i <= 4; i++) start.add(Duration(hours: 6 * i)),
        ],
      );
      expect(
        times(RainPeriod.plus48),
        [
          for (final time in times(RainPeriod.plus24)) time.add(RainPeriod.length),
        ],
      );
    },
  );
}
