/// The places that the user saves, found by the name of their town: see
/// [SavedPlacesStore].
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_storage/settings.dart';

import 'place.dart';
import 'place_name.dart';

/// The name that the user gives to a place, as "Home".
extension type const PlaceName._(String value) {
  factory PlaceName(String value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must not be empty'));
  }

  /// The name of [town], until the user gives another one.
  PlaceName.of(TownName town) : this._(town.value);

  /// [value] without the spaces around it. Null when nothing stays.
  static PlaceName? tryParse(String value) {
    return switch (value.trim()) {
      '' => null,
      final name => PlaceName._(name),
    };
  }
}

/// The saved place that the user chose, by its place. Null: the place of the
/// phone. The app always starts with it.
class ChosenPlace extends Notifier<Place?> {
  @override
  Place? build() {
    return null;
  }

  /// Null: the place of the phone.
  void choose(Place? place) {
    state = place;
  }
}

/// A place that the user saved, with its own [name].
@immutable
class SavedPlace {
  const SavedPlace({
    required this.name,
    required this.place,
    required this.town,
  });

  /// The [town] with its name as the first name.
  SavedPlace.of(Town town)
    : this(
        name: PlaceName.of(town.name),
        place: town.place,
        town: town.name,
      );

  final PlaceName name;

  final Place place;

  final TownName town;

  @override
  int get hashCode {
    return Object.hash(name, place, town);
  }

  /// [name] is the new one. Null: the name of the [town].
  SavedPlace renamed(PlaceName? name) {
    return SavedPlace(
      name: name ?? PlaceName.of(town),
      place: place,
      town: town,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SavedPlace && other.name == name && other.place == place && other.town == town;
  }
}

/// The saved places, in the order of the user, in the private storage of the
/// app. They are private: never in a log or an error.
class SavedPlacesStore extends ChangeNotifier {
  SavedPlacesStore(this._settings);

  /// Its name in the storage. With another one, the user would lose the places.
  static const _name = SettingKey('saved_places');

  List<SavedPlace> _places = const [];

  final Settings _settings;

  List<SavedPlace> get places {
    return _places;
  }

  /// Keeps [place] at the end. A place that is already there stays where it
  /// is.
  Future<void> add(SavedPlace place) async {
    if (_places.any((saved) => saved.place == place.place)) return;
    await _save([..._places, place]);
  }

  /// Reads the stored places. Places that the storage cannot read are not
  /// there: the app starts, and the user saves them again.
  Future<void> load() async {
    _places = List.unmodifiable(_parsed(await _stored()));
    notifyListeners();
  }

  /// Moves the place at [from] to [to], its index after the move.
  Future<void> move({
    required int from,
    required int to,
  }) async {
    final places = [..._places];
    places.insert(to, places.removeAt(from));
    await _save(places);
  }

  Future<void> remove(SavedPlace place) {
    return _save([..._places.where((saved) => saved.place != place.place)]);
  }

  /// Gives [name] to [place]: see [SavedPlace.renamed].
  Future<void> rename(
    SavedPlace place,
    PlaceName? name,
  ) {
    return _save([
      for (final saved in _places) saved.place == place.place ? saved.renamed(name) : saved,
    ]);
  }

  List<SavedPlace> _parsed(String? text) {
    if (text == null) return const [];
    try {
      return switch (jsonDecode(text)) {
        final List<Object?> items => [
          for (final item in items) ?_savedPlace(item),
        ],
        _ => const [],
      };
    } on FormatException {
      return const [];
    }
  }

  Future<void> _save(List<SavedPlace> places) async {
    _places = List.unmodifiable(places);
    notifyListeners();
    try {
      await _settings.setString(
        _name,
        jsonEncode([
          for (final saved in places)
            {
              'latitude': saved.place.latitude.value,
              'longitude': saved.place.longitude.value,
              'name': saved.name.value,
              'town': saved.town.value,
            },
        ]),
      );
    } on PlatformException {
      // The places hold until the app closes.
    }
  }

  Future<String?> _stored() async {
    try {
      return await _settings.getString(_name);
    } on PlatformException {
      return null;
    }
  }
}

/// Null without a name, a town or a place on the map.
SavedPlace? _savedPlace(Object? item) {
  if (item case {
    'latitude': final num latitude,
    'longitude': final num longitude,
    'name': final String name,
    'town': final String town,
  }) {
    return switch ((
      PlaceName.tryParse(name),
      Place.tryParse(
        latitude: latitude.toDouble(),
        longitude: longitude.toDouble(),
      ),
      TownName.tryParse(town),
    )) {
      (final name?, final place?, final town?) => SavedPlace(name: name, place: place, town: town),
      _ => null,
    };
  }
  return null;
}
