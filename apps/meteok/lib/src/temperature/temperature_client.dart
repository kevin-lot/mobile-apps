/// The temperatures of AROME and AROME-PI, from the WCS of the API portal of
/// Météo-France: this file knows their addresses, their runs and their steps.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/retry.dart';

import '../api_key.dart';
import '../place.dart';
import '../rain/arome.dart' show portalKeyHeader;
import '../rain/hourly_forecast.dart';
import '../rain/source_error.dart';
import 'grib.dart';

/// The name of the data: the air, 2 m above the ground.
const _coverage = 'TEMPERATURE__SPECIFIC_HEIGHT_LEVEL_ABOVE_GROUND';

/// A grid smaller than this is read at once.
const _readHere = 100000;

/// A run that answered is the last one for this long.
const _runKept = Duration(minutes: 15);

/// The runs tried before the data is missing: a run comes some hours after
/// its time.
const _runsTried = 5;

/// A zone of the grid: its edges, in degrees.
typedef GridZone = ({double east, double north, double south, double west});

/// The steps of the graph of the next hour at [now]: the step of now, then
/// each 15 minutes to one hour after it.
List<DateTime> nextHourSteps(DateTime now) {
  final first = TemperatureModel.aromePi.stepOf(now);
  return [
    for (var i = 0; i <= 4; i++) first.add(const Duration(minutes: 15) * i),
  ];
}

/// The address of the temperatures of [model] in [zone] at [time], from the
/// run of [run].
Uri temperatureCoverage(
  TemperatureModel model, {
  required DateTime run,
  required DateTime time,
  required GridZone zone,
}) => Uri.https(
  'public-api.meteofrance.fr',
  '/public/${model.service}/GetCoverage',
  {
    'coverageid': '${_coverage}___${_runName(run)}',
    'format': 'application/wmo-grib',
    'service': 'WCS',
    'subset': [
      'time(${_time(time)})',
      'lat(${zone.south},${zone.north})',
      'long(${zone.west},${zone.east})',
      'height(2)',
    ],
    'version': '2.0.1',
  },
);

/// "2026-12-16T23.00.00Z": the run in the name of the data.
String _runName(DateTime run) =>
    '${run.toUtc().toIso8601String().substring(0, 19).replaceAll(':', '.')}Z';

/// "2026-12-16T23:00:00Z": a time of the WCS.
String _time(DateTime time) =>
    '${time.toUtc().toIso8601String().substring(0, 19)}Z';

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
  DateTime runOf(DateTime time) => _floor(time, runEach);

  /// The step of the model at or before [time].
  DateTime stepOf(DateTime time) => _floor(time, step);

  DateTime _floor(DateTime time, Duration length) {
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
       _http = RetryClient(
         client,
         whenError: (error, _) => error is http.ClientException,
       );

  /// The last run that answered, for each model, and when.
  final _runs = <TemperatureModel, ({DateTime found, DateTime run})>{};

  final DateTime Function() _clock;

  final http.Client _http;

  final ApiKey _key;

  /// The temperatures of [model] at [place], at each of [times].
  Future<List<Temperature>> at(
    TemperatureModel model,
    Place place,
    List<DateTime> times,
  ) async {
    // The WCS gives no point: a zone of a few cells around it.
    final margin = model.cell * 2;
    final zone = (
      east: place.longitude + margin,
      north: place.latitude + margin,
      south: place.latitude - margin,
      west: place.longitude - margin,
    );
    // The first finds the run: the others use it.
    final first = await grid(model, zone, times.first);
    final others = await Future.wait([
      for (final time in times.skip(1)) grid(model, zone, time),
    ]);
    return [
      for (final (index, grid) in [first, ...others].indexed)
        if (grid.at(place.latitude, place.longitude) case final value?)
          (time: times[index], value: value),
    ];
  }

  /// The grid of [model] in [zone] at [time], from its last run.
  Future<TemperatureGrid> grid(
    TemperatureModel model,
    GridZone zone,
    DateTime time,
  ) async {
    final now = _clock();
    final kept = _runs[model];
    final fresh = kept != null && now.difference(kept.found) < _runKept;
    final first = fresh ? kept.run : model.runOf(now);
    for (var i = 0; i < _runsTried; i++) {
      final run = first.subtract(model.runEach * i);
      final bytes = await _get(
        temperatureCoverage(model, run: run, time: time, zone: zone),
      );
      // This run does not exist yet, or does not have this time.
      if (bytes == null) continue;
      // A use of the kept run does not make it newer.
      _runs[model] = (found: fresh ? kept.found : now, run: run);
      // A large grid takes time to read: not in the isolate of the screen.
      return bytes.length < _readHere
          ? parseGrib(bytes)
          : compute(parseGrib, bytes);
    }
    throw const SourceError(404);
  }

  /// The data at [address]. Null when the model does not have it.
  Future<Uint8List?> _get(Uri address) async {
    final response = await _http
        .get(address, headers: {portalKeyHeader: _key.value})
        .timeout(sourceTimeout);
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) throw SourceError(response.statusCode);
    return response.bodyBytes;
  }
}
