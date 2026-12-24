import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/providers.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';

class _FakeGeolocator extends GeolocatorPlatform
    with MockPlatformInterfaceMixin {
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

  static Position _paris() => Position(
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

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    settings = locationSettings;
    return _position();
  }

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> requestPermission() {
    requests++;
    return answer.future;
  }
}

void main() {
  test('the sources get the place to about 100 m', () {
    expect(
      roundedPlace(Place(latitude: 44.83784, longitude: -0.57916)),
      Place(latitude: 44.838, longitude: -0.579),
    );
  });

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
      expect(valueOf(await first), Place(latitude: 48.86, longitude: 2.35));
      expect(valueOf(await second), Place(latitude: 48.86, longitude: 2.35));
    },
  );

  for (final exception in [
    TimeoutException('No fix'),
    const PositionUpdateException('No provider'),
  ]) {
    test('$exception: no position, not a network error', () async {
      GeolocatorPlatform.instance = _FakeGeolocator(
        permission: LocationPermission.whileInUse,
        position: () => throw exception,
      );
      expect(failureOf(await currentPlace()), isA<NoPosition>());
    });
  }

  test('the place of the phone comes from the location service', () async {
    GeolocatorPlatform.instance = _FakeGeolocator(
      permission: LocationPermission.whileInUse,
    );
    final container = ProviderContainer.test();
    expect(
      await container.read(devicePlaceProvider.future),
      Place(latitude: 48.86, longitude: 2.35),
    );
  });

  test('Android stops its request at the time limit', () async {
    final geolocator = _FakeGeolocator(
      permission: LocationPermission.whileInUse,
    );
    GeolocatorPlatform.instance = geolocator;
    valueOf(await currentPlace());
    expect(geolocator.settings?.timeLimit, placeTimeout);
  });

  // With 5 seconds, a phone that does not move may give no position.
  test('Android can give a position of the last 2 minutes', () async {
    final geolocator = _FakeGeolocator(
      permission: LocationPermission.whileInUse,
    );
    GeolocatorPlatform.instance = geolocator;
    valueOf(await currentPlace());
    expect(
      geolocator.settings?.toJson(),
      containsPair('maxUpdateAge', placeMaxAge.inMilliseconds),
    );
  });

  testWidgets('a plugin that ignores the time limit: no position after it', (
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
    expect(failureOf(place!), isA<NoPosition>());
  });
}
