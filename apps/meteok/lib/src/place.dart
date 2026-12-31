/// The place of the phone, from the location service of Android.
library;

import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:shared_result/result.dart';

/// The degrees to the north of the equator, from -90 to 90.
extension type const Latitude._(double value) {
  factory Latitude(double value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must be from -90 to 90'));
  }

  static Latitude? tryParse(double value) {
    return value >= -90 && value <= 90 ? Latitude._(value) : null;
  }

  /// The latitude [degrees] to the north of this one, or the pole.
  Latitude moved(double degrees) {
    return Latitude._((value + degrees).clamp(-90, 90));
  }
}

/// The degrees to the east of Greenwich, from -180 to 180.
extension type const Longitude._(double value) {
  factory Longitude(double value) {
    return tryParse(value) ??
        (throw ArgumentError.value(
          value,
          'value',
          'must be from -180 to 180',
        ));
  }

  static Longitude? tryParse(double value) {
    return value >= -180 && value <= 180 ? Longitude._(value) : null;
  }

  /// The longitude [degrees] to the east of this one, or the last one.
  Longitude moved(double degrees) {
    return Longitude._((value + degrees).clamp(-180, 180));
  }
}

/// A place on the map.
extension type const Place._(
  ({Latitude latitude, Longitude longitude}) _value,
) {
  const Place({
    required Latitude latitude,
    required Longitude longitude,
  }) : this._((latitude: latitude, longitude: longitude));

  Latitude get latitude {
    return _value.latitude;
  }

  Longitude get longitude {
    return _value.longitude;
  }

  /// Null when a value is not on the map.
  static Place? tryParse({
    required double latitude,
    required double longitude,
  }) {
    return switch ((Latitude.tryParse(latitude), Longitude.tryParse(longitude))) {
      (final latitude?, final longitude?) => Place(latitude: latitude, longitude: longitude),
      _ => null,
    };
  }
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
  String toString() {
    return message;
  }
}

/// The location service of the phone is off.
final class LocationOff extends LocationFailure {
  const LocationOff();

  @override
  String get message {
    return 'The location is off';
  }
}

/// The user refused the permission. If [forever], Android shows no more
/// question: only the settings of the app can change it.
final class LocationRefused extends LocationFailure {
  const LocationRefused({required this.forever});

  final bool forever;

  @override
  String get message {
    return forever ? 'No permission, forever' : 'No permission';
  }
}

/// The phone found no position in time, for example indoors.
final class NoPosition extends LocationFailure {
  const NoPosition();

  @override
  String get message {
    return 'No position';
  }
}

/// The place of the phone now. It asks for the permission when Android
/// can still show the question.
Future<Result<Place, LocationFailure>> currentPlace() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    return const Err(LocationOff());
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await (_asking ??= Geolocator.requestPermission().whenComplete(() => _asking = null));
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
    return switch (Place.tryParse(
      latitude: position.latitude,
      longitude: position.longitude,
    )) {
      final place? => Ok(place),
      null => const Err(NoPosition()),
    };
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
Future<void> openAppSettings() {
  return Geolocator.openAppSettings();
}

/// Opens the location settings of the phone.
Future<void> openLocationSettings() {
  return Geolocator.openLocationSettings();
}

/// [place] to about 100 m: enough for the rain, and the sources do not know
/// the address of the user.
Place roundedPlace(Place place) {
  return Place(
    latitude: Latitude(_rounded(place.latitude.value)),
    longitude: Longitude(_rounded(place.longitude.value)),
  );
}

double _rounded(double degrees) {
  return (degrees * 1000).round() / 1000;
}
