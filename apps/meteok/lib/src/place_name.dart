/// The names of the places, from the public API of the towns of France.
library;

import 'package:http/http.dart' as http;
import 'package:shared_result/result.dart';

import 'place.dart';
import 'rain/source_failure.dart';

/// A town of France.
extension type const Town._(
  ({String? department, String name, Place place}) _value,
) {
  const Town({
    required String? department,
    required String name,
    required Place place,
  }) : this._((department: department, name: name, place: place));

  String? get department => _value.department;

  String get name => _value.name;

  /// The middle of the town.
  Place get place => _value.place;
}

/// The towns whose name is like [text], the largest first. Two towns can have
/// the same name: [Town.department] tells them apart.
Future<Result<List<Town>, SourceFailure>> searchTowns(
  String text,
  http.Client client,
) async {
  final answer = await _communes(client, {
    'boost': 'population',
    'fields': 'centre,codeDepartement,nom',
    'limit': '10',
    'nom': text,
  });
  return answer.map((items) => [for (final item in items) ?_town(item)]);
}

/// The town of [place]. Null outside France.
Future<Result<String?, SourceFailure>> townOf(
  Place place,
  http.Client client,
) async {
  final answer = await _communes(client, {
    'fields': 'nom',
    'lat': '${place.latitude}',
    'lon': '${place.longitude}',
  });
  return answer.andThen(
    (items) => switch (items) {
      [{'nom': final String name}, ...] => Ok(name),
      [] => const Ok(null),
      _ => const Err(UnreadableAnswer('A town without a name')),
    },
  );
}

/// The towns that the API of the government gives for [query].
Future<Result<List<Object?>, SourceFailure>> _communes(
  http.Client client,
  Map<String, String> query,
) async {
  final body = await bodyOf(
    wholeAnswers(client).get(Uri.https('geo.api.gouv.fr', '/communes', query)),
  );
  return body
      .andThen(jsonOf)
      .andThen(
        (json) => switch (json) {
          final List<Object?> items => Ok(items),
          _ => const Err(UnreadableAnswer('Not a list of towns')),
        },
      );
}

/// Null without its name or its middle.
Town? _town(Object? item) {
  if (item case {
    'centre': {'coordinates': [final num longitude, final num latitude]},
    'nom': final String name,
  }) {
    return Town(
      department: switch (item['codeDepartement']) {
        final String code => code,
        _ => null,
      },
      name: name,
      place: Place(
        latitude: latitude.toDouble(),
        longitude: longitude.toDouble(),
      ),
    );
  }
  return null;
}
