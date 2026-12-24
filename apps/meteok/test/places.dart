/// The places of the tests.
library;

import 'package:meteok/src/place.dart';

/// The middle of Bordeaux.
final Place bordeaux = placeAt(44.8378, -0.5792);

Place placeAt(double latitude, double longitude) =>
    Place(latitude: Latitude(latitude), longitude: Longitude(longitude));
