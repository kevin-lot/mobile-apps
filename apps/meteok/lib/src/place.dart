/// The place of the phone, from the location service of Android.
library;

import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:shared_result/result.dart';

/// A place on the map, in degrees.
extension type const Place._(({double latitude, double longitude}) _value) {
  const Place({required double latitude, required double longitude})
    : this._((latitude: latitude, longitude: longitude));

  double get latitude => _value.latitude;

  double get longitude => _value.longitude;
}

/// The oldest position that Android can give at once. The default of 5 seconds
/// is too short: a phone that does not move may find no new position.
const placeMaxAge = Duration(minutes: 2);

/// The longest wait for a position.
const placeTimeout = Duration(seconds: 20);

/// The open permission request. A reload during the dialog waits for it:
/// Android refuses a second request.
Future<LocationPermission>? _asking;

/// Why the app has no place.
sealed class LocationFailure implements Failure {
  const LocationFailure();

  @override
  String toString() => message;
}

/// The location service of the phone is off.
final class LocationOff extends LocationFailure {
  const LocationOff();

  @override
  String get message => 'The location is off';
}

/// The user refused the permission. If [forever], Android shows no more
/// question: only the settings of the app can change it.
final class LocationRefused extends LocationFailure {
  const LocationRefused({required this.forever});

  final bool forever;

  @override
  String get message => forever ? 'No permission, forever' : 'No permission';
}

/// The phone found no position in time, for example indoors.
final class NoPosition extends LocationFailure {
  const NoPosition();

  @override
  String get message => 'No position';
}

/// The place of the phone now. It asks for the permission when Android
/// can still show the question.
Future<Result<Place, LocationFailure>> currentPlace() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    return const Err(LocationOff());
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await (_asking ??= Geolocator.requestPermission().whenComplete(
      () => _asking = null,
    ));
  }
  if (permission == LocationPermission.deniedForever) {
    return const Err(LocationRefused(forever: true));
  }
  if (permission == LocationPermission.denied) {
    return const Err(LocationRefused(forever: false));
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
    return Ok(
      Place(latitude: position.latitude, longitude: position.longitude),
    );
  } on TimeoutException {
    return const Err(NoPosition());
  } on PositionUpdateException {
    return const Err(NoPosition());
  } on LocationServiceDisabledException {
    // The user turned the location off after the check.
    return const Err(LocationOff());
  } on PermissionDeniedException {
    return const Err(LocationRefused(forever: false));
  }
}

/// Opens the settings of the app, where the user can give the permission.
Future<void> openAppSettings() => Geolocator.openAppSettings();

/// Opens the location settings of the phone.
Future<void> openLocationSettings() => Geolocator.openLocationSettings();

/// [place] to about 100 m: enough for the rain, and the sources do not know
/// the address of the user.
Place roundedPlace(Place place) => Place(
  latitude: _rounded(place.latitude),
  longitude: _rounded(place.longitude),
);

double _rounded(double degrees) => (degrees * 1000).round() / 1000;
