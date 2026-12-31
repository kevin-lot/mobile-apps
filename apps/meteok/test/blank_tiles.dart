/// A map with no network, for the tests.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;

/// A transparent PNG of 1 × 1 pixel.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

/// An image with no rain.
http.Response blankRain(http.Request request) {
  return http.Response.bytes(
    _png,
    200,
    headers: {'content-type': 'image/png'},
  );
}
