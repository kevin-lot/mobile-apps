/// The places of the tests.
library;

import 'package:meteok/src/place.dart';

/// The middle of Bordeaux.
final Place bordeaux = placeAt(latitude: 44.8378, longitude: -0.5792);

Place placeAt({
  required double latitude,
  required double longitude,
}) {
  return Place(
    latitude: Latitude(latitude),
    longitude: Longitude(longitude),
  );
}
