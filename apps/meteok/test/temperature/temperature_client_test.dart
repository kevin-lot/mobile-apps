import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/rain/source_failure.dart';
import 'package:meteok/src/temperature/temperature_client.dart';
import 'package:shared_result/testing.dart';

import '../support/places.dart';

final _grib = File('test/temperature/small.grib').readAsBytesSync();
final _key = PortalKey.tryParse('a-key') ?? (throw StateError('This key is correct'));
final _now = DateTime.utc(2026, 12, 17, 14, 5);
final _place = placeAt(latitude: 44.84, longitude: -0.58);

void main() {
  test(
    'the address names the run and the time, with no key',
    () {
      final address = temperatureCoverage(
        TemperatureModel.arome,
        run: ModelRun(DateTime.utc(2026, 12, 17, 6)),
        time: DateTime.utc(2026, 12, 18, 2),
        zone: GridZone(
          east: Longitude(1),
          north: Latitude(46),
          south: Latitude(44),
          west: Longitude(-2),
        ),
      );
      expect(
        address.queryParameters['coverageid'],
        'TEMPERATURE__SPECIFIC_HEIGHT_LEVEL_ABOVE_GROUND___2026-12-17T06.00.00Z',
      );
      expect(
        address.queryParametersAll['subset'],
        [
          'time(2026-12-18T02:00:00Z)',
          'lat(44.0,46.0)',
          'long(-2.0,1.0)',
          'height(2)',
        ],
      );
      expect('$address', isNot(contains('a-key')));
    },
  );

  test(
    'the next hour: now, then each 15 minutes',
    () {
      expect(
        nextHourSteps(_now),
        [
          for (final minute in [0, 15, 30, 45, 60]) DateTime.utc(2026, 12, 17, 14).add(Duration(minutes: minute)),
        ],
      );
    },
  );

  test(
    'the map of now: now, then each 30 minutes to 3 hours',
    () {
      expect(
        nextHoursSteps(_now),
        [
          for (final minute in [0, 30, 60, 90, 120, 150, 180])
            DateTime.utc(2026, 12, 17, 14).add(Duration(minutes: minute)),
        ],
      );
    },
  );

  test(
    'the steps of a map look for the run one time',
    () async {
      final runs = <String>[];
      final client = TemperatureClient(
        MockClient((request) async {
          final run = _runOf(request);
          runs.add(run);
          return run == '2026-12-17T13.00.00Z' ? http.Response.bytes(_grib, 200) : http.Response('no such data', 404);
        }),
        clock: () => _now,
        key: _key,
      );
      final zone = GridZone(
        east: Longitude(1),
        north: Latitude(46),
        south: Latitude(44),
        west: Longitude(-2),
      );
      final grids = await Future.wait([
        for (final time in nextHoursSteps(_now)) client.grid(TemperatureModel.aromePi, zone, time),
      ]);
      expect(grids.map(valueOf), hasLength(7));
      expect(
        runs,
        [
          '2026-12-17T14.00.00Z',
          for (var i = 0; i < 7; i++) '2026-12-17T13.00.00Z',
        ],
      );
    },
  );

  test(
    'tries the runs from the newest, then keeps the one found',
    () async {
      final runs = <String>[];
      final client = TemperatureClient(
        MockClient((request) async {
          expect(request.headers['apikey'], 'a-key');
          final run = _runOf(request);
          runs.add(run);
          return run == '2026-12-17T12.00.00Z' ? http.Response.bytes(_grib, 200) : http.Response('no such data', 404);
        }),
        clock: () => _now,
        key: _key,
      );

      final temperatures = await client.at(
        TemperatureModel.aromePi,
        _place,
        nextHourSteps(_now),
      );

      expect(
        runs.take(3),
        [
          '2026-12-17T14.00.00Z',
          '2026-12-17T13.00.00Z',
          '2026-12-17T12.00.00Z',
        ],
      );
      expect(
        runs.skip(3),
        everyElement('2026-12-17T12.00.00Z'),
      );
      expect(valueOf(temperatures), hasLength(5));
    },
  );

  test(
    'a kept run that is used does not stay longer: after 15 minutes, the '
    'newest run comes first',
    () async {
      var now = _now;
      final runs = <String>[];
      final client = TemperatureClient(
        MockClient((request) async {
          runs.add(_runOf(request));
          return http.Response.bytes(_grib, 200);
        }),
        clock: () => now,
        key: _key,
      );
      Future<void> read() async {
        valueOf(await client.at(TemperatureModel.aromePi, _place, [now]));
      }

      await read();
      now = _now.add(const Duration(minutes: 10));
      await read();
      // Each 10 minutes, the old run is used again.
      for (final minute in [15, 25, 35, 45, 55]) {
        now = DateTime.utc(2026, 12, 17, 14, minute);
        await read();
      }
      now = DateTime.utc(2026, 12, 17, 15, 1);
      await read();

      expect(runs.first, '2026-12-17T14.00.00Z');
      expect(runs.last, '2026-12-17T15.00.00Z');
    },
  );

  test(
    'a refused key is an error, not an older run',
    () async {
      var requests = 0;
      final client = TemperatureClient(
        MockClient((_) async {
          requests++;
          return http.Response('refused', 401);
        }),
        clock: () => _now,
        key: _key,
      );
      final read = await client.at(TemperatureModel.arome, _place, [_now]);
      expect(failureOf(read), isA<KeyRefused>());
      expect(requests, 1);
    },
  );

  test(
    'no run has the data: an error',
    () async {
      final client = TemperatureClient(
        MockClient((_) async => http.Response('no', 404)),
        clock: () => _now,
        key: _key,
      );
      final read = await client.at(TemperatureModel.arome, _place, [_now]);
      expect(failureOf(read), isA<BadStatus>());
    },
  );
}

String _runOf(http.Request request) {
  return switch (request.url.queryParameters) {
    {'coverageid': final id} => id.split('___').last,
    _ => fail('No coverage in ${request.url}'),
  };
}
