/// The temperatures of AROME and AROME-PI, from the WCS of the API portal of
/// Météo-France: this file knows their addresses, their runs and their steps.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';

import '../api_key.dart';
import '../place.dart';
import '../rain/arome.dart' show portalTime;
import '../rain/hourly_forecast.dart';
import '../rain/source_failure.dart';
import 'grib.dart';

/// A zone of the grid: its edges.
extension type const GridZone._(
  ({Longitude east, Latitude north, Latitude south, Longitude west}) _value,
) {
  const GridZone({
    required Longitude east,
    required Latitude north,
    required Latitude south,
    required Longitude west,
  }) : this._((east: east, north: north, south: south, west: west));

  Longitude get east {
    return _value.east;
  }

  Latitude get north {
    return _value.north;
  }

  Latitude get south {
    return _value.south;
  }

  Longitude get west {
    return _value.west;
  }
}

/// A run of a model: a set of data that starts at [time].
extension type const ModelRun(DateTime time) {
  /// The run [length] before this one.
  ModelRun before(Duration length) {
    return ModelRun(time.subtract(length));
  }
}

/// The last [run] that answered, and when.
extension type const _KeptRun._(({DateTime found, ModelRun run}) _value) {
  const _KeptRun({
    required DateTime found,
    required ModelRun run,
  }) : this._((found: found, run: run));

  DateTime get found {
    return _value.found;
  }

  ModelRun get run {
    return _value.run;
  }
}

/// The name of the data: the air, 2 m above the ground.
const _coverage = 'TEMPERATURE__SPECIFIC_HEIGHT_LEVEL_ABOVE_GROUND';

/// A grid smaller than this is read at once.
const _readHere = 100000;

/// A run that answered is the last one for this long.
const _runKept = Duration(minutes: 15);

/// The runs tried before the data is missing: a run comes some hours after
/// its time.
const _runsTried = 5;

/// A model of the portal: its address, its runs and its steps.
enum TemperatureModel {
  /// Each 15 minutes, for 6 hours, in cells of 0.01°.
  aromePi(
    cell: 0.01,
    runEach: Duration(hours: 1),
    service: 'aromepi/1.0/wcs/MF-NWP-HIGHRES-AROMEPI-001-FRANCE-WCS',
    step: Duration(minutes: 15),
  ),

  /// Each hour, for 51 hours, in cells of 0.025°: all of France is about
  /// 1.4 MB.
  arome(
    cell: 0.025,
    runEach: Duration(hours: 3),
    service: 'arome/1.0/wcs/MF-NWP-HIGHRES-AROME-0025-FRANCE-WCS',
    step: Duration(hours: 1),
  );

  const TemperatureModel({
    required this.cell,
    required this.runEach,
    required this.service,
    required this.step,
  });

  /// The degrees between two cells.
  final double cell;

  final Duration runEach;

  final String service;

  final Duration step;

  /// The run of the model at or before [time].
  ModelRun runOf(DateTime time) {
    return ModelRun(_floor(time, runEach));
  }

  /// The step of the model at or before [time].
  DateTime stepOf(DateTime time) {
    return _floor(time, step);
  }

  DateTime _floor(
    DateTime time,
    Duration length,
  ) {
    final ms = time.toUtc().millisecondsSinceEpoch;
    return DateTime.fromMillisecondsSinceEpoch(
      ms - ms % length.inMilliseconds,
      isUtc: true,
    );
  }
}

/// The temperatures of the models, with the key of the user.
class TemperatureClient {
  /// The server refuses some of the connections that open at the same time:
  /// a new try gets the data.
  TemperatureClient(
    http.Client client, {
    required this._key,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _http = sourceClient(client);

  /// The last run that answered, for each model.
  final _runs = <TemperatureModel, _KeptRun>{};

  /// The first request with no kept run, for each model: it finds the run.
  final _searches = <TemperatureModel, Future<void>>{};

  final DateTime Function() _clock;

  final http.Client _http;

  final PortalKey _key;

  /// The temperatures of [model] at [place], at each of [times].
  Future<Result<List<Temperature>, SourceFailure>> at(
    TemperatureModel model,
    Place place,
    List<DateTime> times,
  ) async {
    // The WCS gives no point: a zone of a few cells around it.
    final margin = model.cell * 2;
    final zone = GridZone(
      east: place.longitude.moved(margin),
      north: place.latitude.moved(margin),
      south: place.latitude.moved(-margin),
      west: place.longitude.moved(-margin),
    );
    // The first finds the run: the others use it.
    final first = await grid(model, zone, times.first);
    if (first case Err(:final failure)) return Err(failure);
    final others = await Future.wait([
      for (final time in times.skip(1)) grid(model, zone, time),
    ]);
    final temperatures = <Temperature>[];
    for (final (index, grid) in [first, ...others].indexed) {
      switch (grid) {
        case Err(:final failure):
          return Err(failure);
        case Ok(:final value):
          if (value.at(place) case final celsius?) {
            temperatures.add(
              Temperature(
                time: times[index],
                value: celsius,
              ),
            );
          }
      }
    }
    return Ok(temperatures);
  }

  /// The grid of [model] in [zone] at [time], from its last run.
  Future<Result<TemperatureGrid, SourceFailure>> grid(
    TemperatureModel model,
    GridZone zone,
    DateTime time,
  ) async {
    // If not, each step of a map tries the same missing runs.
    final search = _searches[model];
    if (search != null) await search;
    if (search != null || _freshRun(model) != null) {
      return _grid(model, zone, time);
    }
    final first = _grid(model, zone, time);
    _searches[model] = first;
    try {
      return await first;
    } finally {
      unawaited(_searches.remove(model));
    }
  }

  _KeptRun? _freshRun(TemperatureModel model) {
    return switch (_runs[model]) {
      final kept? when _clock().difference(kept.found) < _runKept => kept,
      _ => null,
    };
  }

  Future<Result<TemperatureGrid, SourceFailure>> _grid(
    TemperatureModel model,
    GridZone zone,
    DateTime time,
  ) async {
    final now = _clock();
    final kept = _freshRun(model);
    final first = kept?.run ?? model.runOf(now);
    for (var i = 0; i < _runsTried; i++) {
      final run = first.before(model.runEach * i);
      final body = await bodyWithKey(
        _key,
        _http,
        temperatureCoverage(model, run: run, time: time, zone: zone),
      );
      switch (body) {
        // This run does not exist yet, or does not have this time.
        case Err(failure: BadStatus(statusCode: StatusCode.notFound)):
          continue;
        case Err(:final failure):
          return Err(failure);
        case Ok(value: final bytes):
          // A use of the kept run does not make it newer.
          _runs[model] = _KeptRun(found: kept?.found ?? now, run: run);
          // A large grid takes time to read: not in the isolate of the screen.
          return bytes.length < _readHere ? parseGrib(bytes) : compute(parseGrib, bytes);
      }
    }
    return const Err(BadStatus(StatusCode.notFound));
  }
}

/// The steps of the map of now at [now]: each 30 minutes, from now to 3 hours
/// after. AROME-PI has them: its run is under 2 hours old, and goes to 6 hours.
List<DateTime> nextHoursSteps(DateTime now) {
  return _stepsFrom(
    now,
    count: 7,
    each: const Duration(minutes: 30),
  );
}

/// The steps of the graph of the next hour at [now]: the step of now, then
/// each 15 minutes to one hour after it.
List<DateTime> nextHourSteps(DateTime now) {
  return _stepsFrom(
    now,
    count: 5,
    each: const Duration(minutes: 15),
  );
}

/// The address of the temperatures of [model] in [zone] at [time], from [run].
Uri temperatureCoverage(
  TemperatureModel model, {
  required ModelRun run,
  required DateTime time,
  required GridZone zone,
}) {
  return Uri.https(
    'public-api.meteofrance.fr',
    '/public/${model.service}/GetCoverage',
    {
      'coverageid': '${_coverage}___${_runName(run)}',
      'format': 'application/wmo-grib',
      'service': 'WCS',
      'subset': [
        'time(${portalTime(time)})',
        'lat(${zone.south.value},${zone.north.value})',
        'long(${zone.west.value},${zone.east.value})',
        'height(2)',
      ],
      'version': '2.0.1',
    },
  );
}

/// "2026-12-16T23.00.00Z": the run in the name of the data.
String _runName(ModelRun run) {
  return portalTime(run.time).replaceAll(':', '.');
}

List<DateTime> _stepsFrom(
  DateTime now, {
  required int count,
  required Duration each,
}) {
  final first = TemperatureModel.aromePi.stepOf(now);
  return [for (var i = 0; i < count; i++) first.add(each * i)];
}
