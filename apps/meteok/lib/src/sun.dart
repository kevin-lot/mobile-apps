/// The place of the sun in the sky.
library;

import 'dart:math' as math;

import 'place.dart';

/// The sun is up at [place] at [time]. The short formula of the Astronomical
/// Almanac: exact to about one minute.
bool sunIsUp(Place place, DateTime time) {
  const degree = math.pi / 180;
  final days =
      time.difference(DateTime.utc(2000, 1, 1, 12)).inSeconds /
      Duration.secondsPerDay;
  final anomaly = (357.529 + 0.98560028 * days) * degree;
  final longitude =
      (280.459 +
          0.98564736 * days +
          1.915 * math.sin(anomaly) +
          0.02 * math.sin(2 * anomaly)) *
      degree;
  const tilt = 23.439 * degree;
  final ascension = math.atan2(
    math.cos(tilt) * math.sin(longitude),
    math.cos(longitude),
  );
  final declination = math.asin(math.sin(tilt) * math.sin(longitude));
  final hourAngle =
      (280.46062 + 360.98564737 * days + place.longitude.value) * degree -
      ascension;
  final latitude = place.latitude.value * degree;
  final height =
      math.sin(latitude) * math.sin(declination) +
      math.cos(latitude) * math.cos(declination) * math.cos(hourAngle);
  // The air bends the light, and the top of the sun shows first.
  return height > math.sin(-0.833 * degree);
}
