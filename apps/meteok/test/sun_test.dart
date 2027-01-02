import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/sun.dart';

import 'support/places.dart';

void main() {
  final brest = placeAt(latitude: 48.39, longitude: -4.49);
  final strasbourg = placeAt(latitude: 48.58, longitude: 7.75);

  test(
    'Bordeaux: the sunrise and the sunset, to 5 minutes',
    () {
      // The times of the almanac, in UTC.
      for (final (rise, set) in [
        (DateTime.utc(2026, 6, 21, 4, 14), DateTime.utc(2026, 6, 21, 19, 54)),
        (DateTime.utc(2026, 12, 21, 7, 35), DateTime.utc(2026, 12, 21, 16, 25)),
      ]) {
        const margin = Duration(minutes: 5);
        expect(
          sunIsUp(bordeaux, rise.subtract(margin)),
          isFalse,
        );
        expect(
          sunIsUp(bordeaux, rise.add(margin)),
          isTrue,
        );
        expect(
          sunIsUp(bordeaux, set.subtract(margin)),
          isTrue,
        );
        expect(
          sunIsUp(bordeaux, set.add(margin)),
          isFalse,
        );
      }
    },
  );

  test(
    'the sun comes first in the east, and the time zone does not count',
    () {
      final time = DateTime.utc(2026, 12, 21, 7, 40);
      expect(sunIsUp(strasbourg, time), isTrue);
      expect(
        sunIsUp(strasbourg, time.toLocal()),
        isTrue,
      );
      expect(sunIsUp(brest, time), isFalse);
    },
  );
}
