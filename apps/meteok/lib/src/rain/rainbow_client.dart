/// The forecasts and the rain map of Rainbow. The only file that knows their
/// addresses and their format: doc.rainbow.ai.
library;

import 'package:http/http.dart' as http;
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';

import '../api_key.dart';
import '../place.dart';
import 'hourly_forecast.dart';
import 'rain_forecast.dart';
import 'source_failure.dart';

/// A set of data of Rainbow: the API names it by its [time].
extension type const RainbowSnapshot(DateTime time) implements Object {}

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

/// The API of Rainbow, with the key of the user.
class RainbowClient {
  RainbowClient(
    http.Client client, {
    required this._key,
  }) : _http = sourceClient(client);

  final http.Client _http;
  final RainbowKey _key;

  /// The rain and the temperatures of the next hours at [place].
  Future<Result<HourlyForecast, SourceFailure>> hours(Place place) async {
    final json = await _json(
      _address(
        '/weather/v1/forecast/${place.longitude.value}/${place.latitude.value}',
        {'forecast_hours': '$_hours'},
      ),
    );
    return json.andThen(parseHours);
  }

  /// The rain of each minute of the next hour at [place], from [snapshot].
  Future<Result<RainForecast, SourceFailure>> minutes(
    Place place, {
    required RainbowSnapshot snapshot,
  }) async {
    final json = await _json(
      _address(
        '/nowcast/v1/precip-global/${place.longitude.value}/${place.latitude.value}',
      ),
    );
    return json.andThen((json) => parseMinutes(json, updated: snapshot.time));
  }

  /// The last data. This request is free.
  Future<Result<RainbowSnapshot, SourceFailure>> snapshot() async {
    final json = await _json(
      _address(
        '/tiles/v1/snapshot',
        {'layer': 'precip-global'},
      ),
    );
    return json.andThen(
      (json) => switch (json) {
        {'snapshot': final int time} => Ok(RainbowSnapshot(_time(time))),
        _ => const Err(UnreadableAnswer('Not a snapshot')),
      },
    );
  }

  Future<Result<Object?, SourceFailure>> _json(Uri address) async {
    final body = await bodyWithKey(_key, _http, address);
    return switch (body) {
      Err(failure: BadStatus(statusCode: StatusCode.notFound)) => const Err(NoRainForecastHere()),
      _ => body.andThen(jsonOf),
    };
  }
}

/// Reads the JSON answer of the forecast of the next hours.
Result<HourlyForecast, SourceFailure> parseHours(Object? json) {
  if (json case {
    'generatedAtTimestamp': final int updated,
    'timelines': {'hourly': final List<Object?> items},
  }) {
    if (items.isEmpty) return const Err(UnreadableAnswer('No hour'));
    return Ok(
      HourlyForecast(
        steps: [for (final item in items) ?_hour(item)],
        temperatures: [
          for (final item in items)
            if (item case {
              'startTimestamp': final int start,
              'temperature': final num value,
            })
              Temperature(
                time: _time(start),
                value: Celsius(value.toDouble()),
              ),
        ],
        updated: _time(updated),
      ),
    );
  }
  return const Err(
    UnreadableAnswer(
      'Not a forecast of the next hours',
    ),
  );
}

/// Reads the JSON answer of the forecast of each minute, made at [updated].
Result<RainForecast, SourceFailure> parseMinutes(
  Object? json, {
  required DateTime updated,
}) {
  if (json case {'forecast': final List<Object?> items}) {
    if (items.isEmpty) return const Err(UnreadableAnswer('No minute'));
    final minutes = [for (final item in items) ?_minute(item)];
    if (minutes.length < items.length) {
      return const Err(
        UnreadableAnswer(
          'A minute without its rain',
        ),
      );
    }
    return Ok(
      RainForecast(
        minutes: minutes,
        steps: minutes.take(_minutes).toList(),
        updated: updated,
      ),
    );
  }
  return const Err(
    UnreadableAnswer(
      'Not a forecast of each minute',
    ),
  );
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
String rainbowTiles(
  DateTime time, {
  required RainbowSnapshot snapshot,
}) {
  final ahead = time.difference(snapshot.time).inSeconds;
  final (data, forecast) = ahead > 0 ? (snapshot.time, ahead) : (time, 0);
  final seconds = data.millisecondsSinceEpoch ~/ 1000;
  return 'https://$_host/tiles/v1/precip-global/$seconds/$forecast'
      '/{z}/{x}/{y}?color=$_palette';
}

Uri _address(
  String path, [
  Map<String, String>? query,
]) {
  return Uri.https(_host, path, query);
}

/// The rain of an hour. Null with no value: it is not a dry hour.
RainStep? _hour(Object? item) {
  if (item case {
    'precipitationAmount': final num rain,
    'startTimestamp': final int start,
  }) {
    return RainStep(
      end: _time(start).add(const Duration(hours: 1)),
      level: rainLevelOf(RainRate(rain.toDouble())),
      start: _time(start),
    );
  }
  return null;
}

/// Null without its rain or its times.
RainStep? _minute(Object? item) {
  return switch (item) {
    {
      'precipRate': final num rain,
      'timestampBegin': final int start,
      'timestampEnd': final int end,
    } =>
      RainStep(
        end: _time(end),
        level: rainLevelOf(RainRate(rain.toDouble())),
        start: _time(start),
      ),
    _ => null,
  };
}

/// The time of a [timestamp] of the API, in seconds.
DateTime _time(int timestamp) {
  return DateTime.fromMillisecondsSinceEpoch(timestamp * 1000, isUtc: true);
}
