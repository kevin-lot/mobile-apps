/// The name of a place, from the public API of the towns of France.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'place.dart';
import 'rain/source_error.dart';

/// The town of [place]. Null outside France.
Future<String?> townOf(Place place, http.Client client) async {
  final response = await client
      .get(
        Uri.https('geo.api.gouv.fr', '/communes', {
          'fields': 'nom',
          'lat': '${place.latitude}',
          'lon': '${place.longitude}',
        }),
      )
      .timeout(sourceTimeout);
  if (response.statusCode != 200) throw SourceError(response.statusCode);
  return switch (jsonDecode(utf8.decode(response.bodyBytes))) {
    [{'nom': final String name}, ...] => name,
    [] => null,
    _ => throw const FormatException('Not a list of towns'),
  };
}
