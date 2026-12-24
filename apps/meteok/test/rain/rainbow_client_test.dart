import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/rain/rain_forecast.dart';
import 'package:meteok/src/rain/rainbow_client.dart';
import 'package:meteok/src/rain/source_error.dart';

import '../forecasts.dart';

const _place = Place(latitude: 48.86, longitude: 2.35);

void main() {
  final snapshot = DateTime.utc(2026, 12, 11, 22, 40);

  RainbowClient client(http.Response Function(http.Request) answer) =>
      RainbowClient(
        MockClient((request) async => answer(request)),
        key: ApiKey.of('a-key')!,
      );

  test('the next hour only: a step for each minute, with its level', () {
    final forecast = parseMinutes(
      minutesJson([0, 1, 5, 10, 0, 0, 0, 0, 0], later: 50),
      updated: snapshot,
    );
    expect(forecast.updated, snapshot);
    expect(forecast.steps, hasLength(60));
    expect(forecast.minutes, hasLength(240));
    expect(forecast.steps.first.start, firstStep);
    expect(forecast.steps.last.end, stepStart(9));
    expect(forecast.steps.every((step) => step.length.inMinutes == 1), isTrue);
    expect(
      [
        for (final minute in [4, 5, 10, 15, 20]) forecast.steps[minute].level,
      ],
      [
        RainLevel.dry,
        RainLevel.light,
        RainLevel.moderate,
        RainLevel.heavy,
        RainLevel.dry,
      ],
    );
  });

  test('an unknown format is an error, not a dry hour', () {
    for (final json in [
      <String, Object?>{},
      {'forecast': <Object?>[]},
      {
        'forecast': [
          {'timestampBegin': 0, 'timestampEnd': 60},
        ],
      },
    ]) {
      expect(
        () => parseMinutes(json, updated: snapshot),
        throwsFormatException,
      );
    }
  });

  test('the requests: the longitude first, the key in a header', () async {
    final asked = <http.Request>[];
    final rainbow = client((request) {
      asked.add(request);
      return http.Response(
        jsonEncode(switch (request.url.pathSegments.first) {
          'nowcast' => minutesJson(List.filled(9, 0)),
          'tiles' => snapshotJson(snapshot),
          _ => hoursJson([0], start: firstStep),
        }),
        200,
      );
    });
    expect(await rainbow.snapshot(), snapshot);
    await rainbow.minutes(_place, snapshot: snapshot);
    await rainbow.hours(_place);
    expect(asked.map((request) => '${request.url}'), [
      'https://api.rainbow.ai/tiles/v1/snapshot?layer=precip-global',
      'https://api.rainbow.ai/nowcast/v1/precip-global/2.35/48.86',
      'https://api.rainbow.ai/weather/v1/forecast/2.35/48.86?forecast_hours=49',
    ]);
    expect(asked.map((request) => request.headers[rainbowKeyHeader]).toSet(), {
      'a-key',
    });
  });

  test('the tiles: what Rainbow saw, then its forecast', () {
    final seconds = snapshot.millisecondsSinceEpoch ~/ 1000;
    expect(
      [
        for (final minutes in [-10, 0, 20])
          rainbowTiles(
            snapshot.add(Duration(minutes: minutes)),
            snapshot: snapshot,
          ),
      ],
      [
        for (final step in [
          '${seconds - 600}/0',
          '$seconds/0',
          '$seconds/1200',
        ])
          'https://api.rainbow.ai/tiles/v1/precip-global/$step'
              '/{z}/{x}/{y}?color=dbz_u8',
      ],
    );
  });

  test('the errors: no forecast here, a status, no network', () async {
    await expectLater(
      client((_) => http.Response('', 404)).hours(_place),
      throwsA(isA<NoRainForecastHere>()),
    );
    await expectLater(
      client((_) => http.Response('', 429)).hours(_place),
      throwsA(
        isA<SourceError>().having((e) => e.statusCode, 'statusCode', 429),
      ),
    );
    await expectLater(
      client((request) => throw http.ClientException('', request.url))
          .hours(_place),
      throwsA(isA<SourceUnreachable>()),
    );
  });

  test('the steps of the map: 3 before now, now, and 3 after it', () {
    final steps = rainbowSteps(DateTime.utc(2026, 12, 11, 22, 47, 30));
    expect(steps.first, DateTime.utc(2026, 12, 11, 22, 10));
    expect(steps[3], snapshot);
    expect(steps.last, DateTime.utc(2026, 12, 11, 23, 10));
    expect(steps, hasLength(7));
  });
}
