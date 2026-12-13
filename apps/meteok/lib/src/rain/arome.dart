/// The rain maps of AROME and AROME-PI, the models of Météo-France: this file
/// knows the address, the layers and the steps of their WMS.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/retry.dart';
import 'package:latlong2/latlong.dart';

import '../portal_key.dart';
import 'meteo_france_client.dart';

/// The header of the key of the API portal. Never in the address: an error
/// shows the address.
const portalKeyHeader = 'apikey';

const _pngEnd = [0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82];

const _pngStart = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

/// The rain at [time] from [south] west to [north] east, [width] pixels wide.
/// No run in the address: the WMS gives the last run.
Uri aromeImage(
  AromeModel model, {
  required LatLng north,
  required LatLng south,
  required DateTime time,
  required int width,
}) =>
    Uri.https('public-api.meteofrance.fr', '/public/${model._service}/GetMap', {
      // WMS 1.3.0 in EPSG:4326: the latitude first.
      'bbox': [
        south.latitude,
        south.longitude,
        north.latitude,
        north.longitude,
      ].join(','),
      'crs': 'EPSG:4326',
      'format': 'image/png',
      'height': '${_height(north: north, south: south, width: width)}',
      'layers': model._layer,
      'request': 'GetMap',
      'service': 'WMS',
      'styles': model._style,
      'time': _wmsTime(time),
      'transparent': 'true',
      'version': '1.3.0',
      'width': '$width',
    });

/// The step of [now] in the middle, with the 3 quarters of an hour before it
/// and the 3 after it. The WMS keeps the images of the last days.
List<DateTime> aromePiSteps(DateTime now) {
  const model = AromeModel.aromePi;
  final middle = model.stepOf(now);
  return [for (var i = -3; i <= 3; i++) middle.add(model.step * i)];
}

/// The WMS draws as many pixels for a degree of latitude as of longitude.
/// With another height, it leaves a part of the image empty.
int _height({
  required LatLng north,
  required LatLng south,
  required int width,
}) {
  final degrees = north.latitude - south.latitude;
  final pixels = width * degrees / (north.longitude - south.longitude);
  return math.max(1, pixels.round());
}

/// [bytes] are a full PNG: its first 8 bytes and its last part, IEND. An image
/// that is cut or empty would look like dry weather.
bool _isPng(Uint8List bytes) =>
    bytes.length > _pngStart.length + _pngEnd.length &&
    listEquals(bytes.sublist(0, _pngStart.length), _pngStart) &&
    listEquals(bytes.sublist(bytes.length - _pngEnd.length), _pngEnd);

/// "2026-12-11T23:00:00Z": the format of the times of the WMS.
String _wmsTime(DateTime time) =>
    '${time.toUtc().toIso8601String().substring(0, 19)}Z';

/// A model of Météo-France on its API portal.
enum AromeModel {
  /// The next 2 days: a new run each 3 hours.
  arome(
    label: 'AROME',
    // Its rain rate, in the colors of a radar: the default style.
    layer: 'REFLECTIVITY_MAX_DBZ__GROUND_OR_WATER_SURFACE',
    service: 'arome/1.0/wms/MF-NWP-HIGHRES-AROME-001-FRANCE-WMS',
    step: Duration(hours: 1),
    style: '',
  ),

  /// The next 6 hours, the immediate forecast: a new run each hour.
  aromePi(
    label: 'AROME-PI',
    layer: 'TOTAL_PRECIPITATION_RATE__GROUND_OR_WATER_SURFACE',
    service: 'aromepi/1.0/wms/MF-NWP-HIGHRES-AROMEPI-001-FRANCE-WMS',
    step: Duration(minutes: 15),
    style: 'RFLCTVT_MAX__GROUND__SHADING',
  );

  const AromeModel({
    required this.label,
    required this.step,
    required this._layer,
    required this._service,
    required this._style,
  });

  /// Its name on the portal.
  final String label;

  /// The time between two images.
  final Duration step;

  final String _layer;

  final String _service;
  final String _style;

  /// The step of [time]: the last one that started.
  DateTime stepOf(DateTime time) {
    final utc = time.toUtc();
    return utc.subtract(
      Duration(microseconds: utc.microsecondsSinceEpoch % step.inMicroseconds),
    );
  }
}

/// The images of the models, with the key of the user.
class AromeClient {
  /// The server refuses some of the connections that open at the same time,
  /// as for the steps of the map: a new try gets the image.
  AromeClient(http.Client client, {required this._key})
    : _http = RetryClient(
        client,
        whenError: (error, _) => error is http.ClientException,
      );

  final http.Client _http;

  final PortalKey _key;

  /// The image at [address], from [aromeImage].
  Future<Uint8List> image(Uri address) async {
    final response = await _get(address);
    if (response.statusCode != 200) {
      throw MeteoFranceError(response.statusCode);
    }
    final image = response.bodyBytes;
    // A WMS can also give its errors as a text, with the status 200.
    if (!_isPng(image)) throw const FormatException('Not an image');
    return image;
  }

  /// Météo-France refuses the key for [model], at [now]: a key opens only the
  /// APIs that its user had when they made it.
  Future<bool> refusesKey(AromeModel model, DateTime now) async {
    // The smallest image: only the answer of Météo-France is necessary.
    final response = await _get(
      aromeImage(
        model,
        north: const LatLng(46.1, 2.1),
        south: const LatLng(46, 2),
        time: model.stepOf(now),
        width: 1,
      ),
    );
    return response.statusCode == 401 || response.statusCode == 403;
  }

  Future<http.Response> _get(Uri address) => _http
      .get(address, headers: {portalKeyHeader: _key.value})
      .timeout(meteoFranceTimeout);
}
