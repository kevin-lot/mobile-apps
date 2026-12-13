/// A map with no network, for the tests.
library;

import 'dart:convert';

import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

/// A transparent PNG of 1 × 1 pixel.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

/// An image with no rain.
http.Response blankRain(http.Request request) =>
    http.Response.bytes(_png, 200, headers: {'content-type': 'image/png'});

/// Blank tiles, for `mapTilesProvider`.
class BlankTiles extends TileProvider {
  BlankTiles();

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_png);
}
