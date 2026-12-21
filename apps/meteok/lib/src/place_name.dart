/// The names of the places, from the public API of the towns of France.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'place.dart';
import 'rain/source_error.dart';

/// A town of France, with its middle.
typedef Town = ({String? department, String name, Place place});

/// The towns whose name is like [text], the largest first. Two towns can have
/// the same name: [Town.department] tells them apart.
Future<List<Town>> searchTowns(String text, http.Client client) async {
  final response = await client
      .get(
        Uri.https('geo.api.gouv.fr', '/communes', {
          'boost': 'population',
          'fields': 'centre,codeDepartement,nom',
          'limit': '10',
          'nom': text,
        }),
      )
      .timeout(sourceTimeout);
  if (response.statusCode != 200) throw SourceError(response.statusCode);
  return switch (jsonDecode(utf8.decode(response.bodyBytes))) {
    final List<Object?> items => [
      for (final item in items)
        if (item case {
          'centre': {'coordinates': [final num longitude, final num latitude]},
          'nom': final String name,
        })
          (
            department: switch (item['codeDepartement']) {
              final String code => code,
              _ => null,
            },
            name: name,
            place: (
              latitude: latitude.toDouble(),
              longitude: longitude.toDouble(),
            ),
          ),
    ],
    _ => throw const FormatException('Not a list of towns'),
  };
}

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
