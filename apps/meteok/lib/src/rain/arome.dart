/// The rain maps of AROME, the model of Météo-France for the next 2 days: this
/// file knows the address, the layer and the steps of its WMS.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';

import '../api_key.dart';
import 'source_failure.dart';

/// The header of the key of the API portal. Never in the address: an error
/// shows the address.
const portalKeyHeader = 'apikey';

/// The data has a value each 0.01 degree.
const _pixelsForDegree = 100;

/// The last part of a PNG: IEND.
const _pngEnd = [0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82];

const _pngStart = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

const _service = 'arome/1.0/wms/MF-NWP-HIGHRES-AROME-001-FRANCE-WMS';

/// The zone of the model. The WMS refuses an image that goes out of it.
final _zone = LatLngBounds(const LatLng(55.4, -12), const LatLng(37.5, 16));

/// The images of the model, with the key of the user.
class AromeClient {
  /// The server refuses some of the connections that open at the same time,
  /// as for the steps of the map: a new try gets the image.
  AromeClient(http.Client client, {required this._key})
    : _http = sourceClient(client);

  final http.Client _http;

  final PortalKey _key;

  /// The image at [address], from [aromeImage].
  Future<Result<Uint8List, SourceFailure>> image(Uri address) async {
    final body = await _body(address);
    // A WMS can also give its errors as a text, with the status 200.
    return body.andThen(
      (image) => isPng(image)
          ? Ok(image)
          : const Err(UnreadableAnswer('Not an image')),
    );
  }

  /// Météo-France refuses the key, at [now]: a key opens only the APIs that
  /// its user had when they made it.
  Future<Result<bool, SourceFailure>> refusesKey(DateTime now) async {
    // The smallest image: only the answer of Météo-France is necessary.
    final body = await _body(
      aromeImage(
        LatLngBounds(const LatLng(46, 2), const LatLng(46.01, 2.01)),
        time: aromeStep(now),
      ),
    );
    return switch (body) {
      Err(failure: BadStatus(:final statusCode)) => Ok(
        statusCode == StatusCode.unauthorized ||
            statusCode == StatusCode.forbidden,
      ),
      _ => body.map((_) => false),
    };
  }

  Future<Result<Uint8List, SourceFailure>> _body(Uri address) =>
      bodyOf(_http.get(address, headers: {portalKeyHeader: _key.value}));
}

/// The rain at [time] in [zone]. No run in the address: the WMS gives the last
/// run.
Uri aromeImage(LatLngBounds zone, {required DateTime time}) =>
    Uri.https('public-api.meteofrance.fr', '/public/$_service/GetMap', {
      // WMS 1.3.0 in EPSG:4326: the latitude first.
      'bbox': [zone.south, zone.west, zone.north, zone.east].join(','),
      'crs': 'EPSG:4326',
      'format': 'image/png',
      'height': _pixels(zone.north - zone.south),
      // Its rain rate, in the colors of a radar: the default style.
      'layers': 'REFLECTIVITY_MAX_DBZ__GROUND_OR_WATER_SURFACE',
      'request': 'GetMap',
      'service': 'WMS',
      'styles': '',
      'time': portalTime(time),
      'transparent': 'true',
      'version': '1.3.0',
      'width': _pixels(zone.east - zone.west),
    });

/// The step of [time]: AROME has an image for each full hour.
DateTime aromeStep(DateTime time) {
  final utc = time.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day, utc.hour);
}

/// The zone of the image for the [visible] part of a map, in the zone of the
/// model. Null when the map is out of it.
LatLngBounds? aromeZone(LatLngBounds visible) {
  // Full degrees: the image stays the same when the phone moves a little.
  final east = math.min(_zone.east, visible.east.ceilToDouble());
  final north = math.min(_zone.north, visible.north.ceilToDouble());
  final south = math.max(_zone.south, visible.south.floorToDouble());
  final west = math.max(_zone.west, visible.west.floorToDouble());
  if (west >= east || south >= north) return null;
  return LatLngBounds(LatLng(south, west), LatLng(north, east));
}

/// [bytes] are a full PNG: its first 8 bytes and its last part. An image
/// that is cut or empty would look like dry weather.
bool isPng(Uint8List bytes) =>
    bytes.length > _pngStart.length + _pngEnd.length &&
    listEquals(bytes.sublist(0, _pngStart.length), _pngStart) &&
    listEquals(bytes.sublist(bytes.length - _pngEnd.length), _pngEnd);

/// "2026-12-11T23:00:00Z": a time for the API portal of Météo-France.
String portalTime(DateTime time) =>
    '${time.toUtc().toIso8601String().substring(0, 19)}Z';

/// As many pixels for a degree of latitude as of longitude: if not, the WMS
/// leaves a part of the image empty.
String _pixels(double degrees) => '${(degrees * _pixelsForDegree).round()}';
