/// The names of the places, from the public API of the towns of France.
library;

import 'package:http/http.dart' as http;
import 'package:shared_result/result.dart';

import 'place.dart';
import 'rain/source_failure.dart';

/// The code of a department of France, as "33" or "2A".
extension type const DepartmentCode._(String value) {
  factory DepartmentCode(String value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must not be empty'));
  }

  static DepartmentCode? tryParse(String value) {
    return value.trim().isEmpty ? null : DepartmentCode._(value);
  }
}

/// A town of France.
extension type const Town._(
  ({DepartmentCode? department, TownName name, Place place}) _value,
) {
  const Town({
    required DepartmentCode? department,
    required TownName name,
    required Place place,
  }) : this._((department: department, name: name, place: place));

  DepartmentCode? get department {
    return _value.department;
  }

  TownName get name {
    return _value.name;
  }

  /// The middle of the town.
  Place get place {
    return _value.place;
  }
}

/// The name of a town in geo.api.gouv.fr.
extension type const TownName._(String value) {
  factory TownName(String value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must not be empty'));
  }

  static TownName? tryParse(String value) {
    return value.trim().isEmpty ? null : TownName._(value);
  }
}

/// The towns whose name is like [text], the largest first. Two towns can have
/// the same name: [Town.department] tells them apart.
Future<Result<List<Town>, SourceFailure>> searchTowns(
  String text,
  http.Client client,
) async {
  final answer = await _communes(
    client,
    {
      'boost': 'population',
      'fields': 'centre,codeDepartement,nom',
      'limit': '10',
      'nom': text,
    },
  );
  return answer.map((items) => [for (final item in items) ?_town(item)]);
}

/// The town of [place]. Null outside France.
Future<Result<TownName?, SourceFailure>> townOf(
  Place place,
  http.Client client,
) async {
  final answer = await _communes(
    client,
    {
      'fields': 'nom',
      'lat': '${place.latitude.value}',
      'lon': '${place.longitude.value}',
    },
  );
  return answer.andThen(
    (items) => switch (items) {
      [] => const Ok(null),
      [final item, ...] => switch (_townName(item)) {
        final name? => Ok(name),
        null => const Err(
          UnreadableAnswer(
            'A town without a name',
          ),
        ),
      },
    },
  );
}

/// The towns that the API of the government gives for [query].
Future<Result<List<Object?>, SourceFailure>> _communes(
  http.Client client,
  Map<String, String> query,
) async {
  final body = await bodyOf(
    wholeAnswers(client).get(
      Uri.https(
        'geo.api.gouv.fr',
        '/communes',
        query,
      ),
    ),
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
  final name = _townName(item);
  if (name == null) return null;
  if (item case {
    'centre': {'coordinates': [final num longitude, final num latitude]},
  }) {
    final place = Place.tryParse(
      latitude: latitude.toDouble(),
      longitude: longitude.toDouble(),
    );
    if (place == null) return null;
    return Town(
      department: switch (item['codeDepartement']) {
        final String code => DepartmentCode.tryParse(code),
        _ => null,
      },
      name: name,
      place: place,
    );
  }
  return null;
}

TownName? _townName(Object? item) {
  return switch (item) {
    {'nom': final String name} => TownName.tryParse(name),
    _ => null,
  };
}
