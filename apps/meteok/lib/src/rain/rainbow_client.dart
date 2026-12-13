/// The forecasts and the rain map of Rainbow. The only file that knows their
/// addresses and their format: doc.rainbow.ai.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/retry.dart';

import '../api_key.dart';
import '../place.dart';
import 'hourly_forecast.dart';
import 'rain_forecast.dart';
import 'source_error.dart';

/// The header of the key. Never in the address: an error shows the address.
const rainbowKeyHeader = 'Ocp-Apim-Subscription-Key';

/// The time between two images of the map, and between two snapshots.
const rainbowStep = Duration(minutes: 10);

/// The zoom of the tiles: the rain has cells of 1 km, and a pixel here is
/// about 900 m. More zoom only costs more requests.
const rainbowZoom = 7;

const _host = 'api.rainbow.ai';

/// Two periods of 24 hours, and one hour more: the hour can change before the
/// next reading.
const _hours = 49;

/// The minutes of the next hour. The API gives 4 hours: the others are for the
/// graph of the next 24 hours.
const _minutes = 60;

/// The raw values of the rain: the app gives them its own colors.
const _palette = 'dbz_u8';

/// Reads the JSON answer of the forecast of the next hours.
HourlyForecast parseHours(Object? json) {
  if (json case {
    'generatedAtTimestamp': final int updated,
    'timelines': {'hourly': final List<Object?> items},
  }) {
    if (items.isEmpty) throw const FormatException('No hour');
    return HourlyForecast(
      steps: [for (final item in items) ?_hour(item)],
      temperatures: [
        for (final item in items)
          if (item case {
            'startTimestamp': final int start,
            'temperature': final num value,
          })
            (time: _time(start), value: value.toDouble()),
      ],
      updated: _time(updated),
    );
  }
  throw const FormatException('Not a forecast of the next hours');
}

/// Reads the JSON answer of the forecast of each minute, made at [updated].
RainForecast parseMinutes(Object? json, {required DateTime updated}) {
  if (json case {'forecast': final List<Object?> items}) {
    if (items.isEmpty) throw const FormatException('No minute');
    final minutes = [for (final item in items) _minute(item)];
    return RainForecast(
      minutes: minutes,
      steps: minutes.take(_minutes).toList(),
      updated: updated,
    );
  }
  throw const FormatException('Not a forecast of each minute');
}

/// The step of [now] in the middle, with the 3 steps before it and the 3 after
/// it.
List<DateTime> rainbowSteps(DateTime now) {
  final utc = now.toUtc();
  final middle = utc.subtract(
    Duration(
      microseconds: utc.microsecondsSinceEpoch % rainbowStep.inMicroseconds,
    ),
  );
  return [for (var i = -3; i <= 3; i++) middle.add(rainbowStep * i)];
}

/// The address of the tiles at [time], for a layer of flutter_map: what Rainbow
/// saw before [snapshot], and its forecast after it. A tile never changes.
String rainbowTiles(DateTime time, {required DateTime snapshot}) {
  final ahead = time.difference(snapshot).inSeconds;
  final (data, forecast) = ahead > 0 ? (snapshot, ahead) : (time, 0);
  final seconds = data.millisecondsSinceEpoch ~/ 1000;
  return 'https://$_host/tiles/v1/precip-global/$seconds/$forecast'
      '/{z}/{x}/{y}?color=$_palette';
}

Uri _address(String path, [Map<String, String>? query]) =>
    Uri.https(_host, path, query);

/// The rain of an hour. Null with no value: it is not a dry hour.
RainStep? _hour(Object? item) {
  if (item case {
    'precipitationAmount': final num rain,
    'startTimestamp': final int start,
  }) {
    return RainStep(
      end: _time(start).add(const Duration(hours: 1)),
      level: rainLevelOf(rain.toDouble()),
      start: _time(start),
    );
  }
  return null;
}

Object? _json(http.Response response) =>
    jsonDecode(utf8.decode(response.bodyBytes));

RainStep _minute(Object? item) => switch (item) {
  {
    'precipRate': final num rain,
    'timestampBegin': final int start,
    'timestampEnd': final int end,
  } =>
    RainStep(
      end: _time(end),
      level: rainLevelOf(rain.toDouble()),
      start: _time(start),
    ),
  _ => throw const FormatException('A minute without its rain'),
};

/// The time of a [timestamp] of the API, in seconds.
DateTime _time(int timestamp) =>
    DateTime.fromMillisecondsSinceEpoch(timestamp * 1000, isUtc: true);

/// The API of Rainbow, with the key of the user.
class RainbowClient {
  RainbowClient(http.Client client, {required this._key})
    : _http = RetryClient(
        client,
        whenError: (error, _) => error is http.ClientException,
      );

  final http.Client _http;
  final ApiKey _key;

  /// The rain and the temperatures of the next hours at [place].
  Future<HourlyForecast> hours(Place place) async => parseHours(
    _json(
      await _get(
        _address('/weather/v1/forecast/${place.longitude}/${place.latitude}', {
          'forecast_hours': '$_hours',
        }),
      ),
    ),
  );

  /// The rain of each minute of the next hour at [place], from [snapshot].
  Future<RainForecast> minutes(
    Place place, {
    required DateTime snapshot,
  }) async => parseMinutes(
    _json(
      await _get(
        _address(
          '/nowcast/v1/precip-global/${place.longitude}/${place.latitude}',
        ),
      ),
    ),
    updated: snapshot,
  );

  /// The time of the last data. This request is free.
  Future<DateTime> snapshot() async {
    final response = await _get(
      _address('/tiles/v1/snapshot', {'layer': 'precip-global'}),
    );
    return switch (_json(response)) {
      {'snapshot': final int time} => _time(time),
      _ => throw const FormatException('Not a snapshot'),
    };
  }

  Future<http.Response> _get(Uri address) async {
    final http.Response response;
    try {
      response = await _http
          .get(address, headers: {rainbowKeyHeader: _key.value})
          .timeout(sourceTimeout);
    } on http.ClientException {
      throw const SourceUnreachable();
    }
    if (response.statusCode == 404) throw const NoRainForecastHere();
    if (response.statusCode != 200) throw SourceError(response.statusCode);
    return response;
  }
}
