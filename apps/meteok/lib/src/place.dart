/// The place of the phone, from the location service of Android. On Linux,
/// a fixed place: see [placeSourceFor].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// The middle of Bordeaux: the place of the tests on Linux.
const bordeaux = (latitude: 44.8378, longitude: -0.5792);

/// The oldest position that Android can give at once. The default of 5 seconds
/// is too short: a phone that does not move may find no new position.
const placeMaxAge = Duration(minutes: 2);

/// The longest wait for a position.
const placeTimeout = Duration(seconds: 20);

/// The open permission request. A reload during the dialog waits for it:
/// Android refuses a second request.
Future<LocationPermission>? _asking;

typedef Place = ({double latitude, double longitude});

/// The place of the phone now. It asks for the permission when Android
/// can still show the question.
Future<Place> currentPlace() async {
  if (!await Geolocator.isLocationServiceEnabled()) throw const LocationOff();
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await (_asking ??= Geolocator.requestPermission().whenComplete(
      () => _asking = null,
    ));
  }
  if (permission == LocationPermission.deniedForever) {
    throw const LocationRefused(forever: true);
  }
  if (permission == LocationPermission.denied) {
    throw const LocationRefused(forever: false);
  }
  try {
    // A shower is 1 to 3 km wide: a position to about 100 m is enough. At
    // its timeLimit, Android also stops its request of a position.
    final position = await Geolocator.getCurrentPosition(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.medium,
        maxUpdateAge: placeMaxAge,
        timeLimit: placeTimeout,
      ),
    ).timeout(placeTimeout);
    return (latitude: position.latitude, longitude: position.longitude);
  } on TimeoutException {
    throw const NoPosition();
  } on LocationServiceDisabledException {
    // The user turned the location off after the check.
    throw const LocationOff();
  } on PermissionDeniedException {
    throw const LocationRefused(forever: false);
  }
}

/// Opens the settings of the app, where the user can give the permission.
Future<void> openAppSettings() => Geolocator.openAppSettings();

/// Opens the location settings of the phone.
Future<void> openLocationSettings() => Geolocator.openLocationSettings();

/// Where the app finds its place on [platform]. On Linux, a fixed place: the
/// location of a computer is not a test of the phone.
PlaceSource placeSourceFor(TargetPlatform platform) => switch (platform) {
  TargetPlatform.linux => const FixedPlace(bordeaux),
  _ => const DevicePlace(),
};

/// [place] to about 100 m: enough for the rain, and the sources do not know
/// the address of the user.
Place roundedPlace(Place place) =>
    (latitude: _rounded(place.latitude), longitude: _rounded(place.longitude));

double _rounded(double degrees) => (degrees * 1000).round() / 1000;

/// Why the app has no place.
sealed class LocationProblem implements Exception {
  const LocationProblem();
}

/// Where the app finds the place of the user.
abstract interface class PlaceSource {
  /// The place now. It throws a [LocationProblem] when there is none.
  Future<Place> current();
}

/// The place from the location service of the device.
final class DevicePlace implements PlaceSource {
  const DevicePlace();

  @override
  Future<Place> current() => currentPlace();
}

/// Always the same [place].
final class FixedPlace implements PlaceSource {
  const FixedPlace(this.place);

  final Place place;

  @override
  Future<Place> current() async => place;
}

/// The location service of the phone is off.
final class LocationOff extends LocationProblem {
  const LocationOff();
}

/// The user refused the permission. If [forever], Android shows no more
/// question: only the settings of the app can change it.
final class LocationRefused extends LocationProblem {
  const LocationRefused({required this.forever});

  final bool forever;
}

/// The phone found no position in time, for example indoors.
final class NoPosition extends LocationProblem {
  const NoPosition();
}
