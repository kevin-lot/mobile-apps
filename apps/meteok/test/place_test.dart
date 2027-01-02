import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/providers.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';

import 'support/places.dart';

class _FakeGeolocator extends GeolocatorPlatform with MockPlatformInterfaceMixin {
  _FakeGeolocator({
    this.permission = LocationPermission.denied,
    FutureOr<Position> Function()? position,
  }) : _position = position ?? _paris;

  final answer = Completer<LocationPermission>();
  var requests = 0;

  final LocationPermission permission;

  /// The settings of the last request of a position.
  LocationSettings? settings;

  final FutureOr<Position> Function() _position;

  static Position _paris() {
    return Position(
      accuracy: 50,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      latitude: 48.86,
      longitude: 2.35,
      speed: 0,
      speedAccuracy: 0,
      timestamp: DateTime(2026),
    );
  }

  @override
  Future<LocationPermission> checkPermission() async {
    return permission;
  }

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) async {
    settings = locationSettings;
    return _position();
  }

  @override
  Future<bool> isLocationServiceEnabled() async {
    return true;
  }

  @override
  Future<LocationPermission> requestPermission() {
    requests++;
    return answer.future;
  }
}

void main() {
  test(
    'a value out of the map is not a place',
    () {
      expect(
        () => Latitude(90.1),
        throwsArgumentError,
      );
      expect(
        () => Longitude(-180.1),
        throwsArgumentError,
      );
      expect(
        Place.tryParse(latitude: 90, longitude: -180),
        isNotNull,
      );
      expect(
        Place.tryParse(latitude: 91, longitude: 0),
        isNull,
      );
      expect(
        Place.tryParse(latitude: 0, longitude: double.nan),
        isNull,
      );
    },
  );

  test(
    'a move stops at the edge of the map',
    () {
      expect(Latitude(89.9).moved(1).value, 90);
      expect(Longitude(-179.9).moved(-1).value, -180);
    },
  );

  test(
    'the sources get the place to about 100 m',
    () {
      expect(
        roundedPlace(
          placeAt(
            latitude: 44.83784,
            longitude: -0.57916,
          ),
        ),
        placeAt(latitude: 44.838, longitude: -0.579),
      );
    },
  );

  test(
    'a reading during the permission dialog waits for the same dialog',
    () async {
      final geolocator = _FakeGeolocator();
      GeolocatorPlatform.instance = geolocator;
      final first = currentPlace();
      final second = currentPlace();
      await pumpEventQueue();
      expect(geolocator.requests, 1);
      geolocator.answer.complete(LocationPermission.whileInUse);
      expect(
        valueOf(await first),
        placeAt(latitude: 48.86, longitude: 2.35),
      );
      expect(
        valueOf(await second),
        placeAt(latitude: 48.86, longitude: 2.35),
      );
    },
  );

  for (final exception in [
    TimeoutException('No fix'),
    const PositionUpdateException('No provider'),
  ]) {
    test(
      '$exception: no position, not a network error',
      () async {
        GeolocatorPlatform.instance = _FakeGeolocator(
          permission: LocationPermission.whileInUse,
          position: () => throw exception,
        );
        expect(
          failureOf(await currentPlace()),
          isA<NoPosition>(),
        );
      },
    );
  }

  test(
    'the place of the phone comes from the location service',
    () async {
      GeolocatorPlatform.instance = _FakeGeolocator(permission: LocationPermission.whileInUse);
      final container = ProviderContainer.test();
      expect(
        await container.read(devicePlaceProvider.future),
        placeAt(latitude: 48.86, longitude: 2.35),
      );
    },
  );

  test(
    'Android stops its request at the time limit',
    () async {
      final geolocator = _FakeGeolocator(permission: LocationPermission.whileInUse);
      GeolocatorPlatform.instance = geolocator;
      valueOf(await currentPlace());
      expect(
        geolocator.settings?.timeLimit,
        placeTimeout,
      );
    },
  );

  // With 5 seconds, a phone that does not move may give no position.
  test(
    'Android can give a position of the last 2 minutes',
    () async {
      final geolocator = _FakeGeolocator(permission: LocationPermission.whileInUse);
      GeolocatorPlatform.instance = geolocator;
      valueOf(await currentPlace());
      expect(
        geolocator.settings?.toJson(),
        containsPair(
          'maxUpdateAge',
          placeMaxAge.inMilliseconds,
        ),
      );
    },
  );

  testWidgets(
    'a plugin that ignores the time limit: no position after it',
    (
      tester,
    ) async {
      GeolocatorPlatform.instance = _FakeGeolocator(
        permission: LocationPermission.unableToDetermine,
        position: () => Completer<Position>().future,
      );
      Result<Place, LocationFailure>? place;
      unawaited(
        currentPlace().then<void>((found) {
          place = found;
        }),
      );
      await tester.pump(placeTimeout - const Duration(seconds: 1));
      expect(place, isNull);
      await tester.pump(const Duration(seconds: 1));
      expect(
        place,
        isA<Err<Place, LocationFailure>>(),
      );
      if (place case final place?) expect(failureOf(place), isA<NoPosition>());
    },
  );
}
