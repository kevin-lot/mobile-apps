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

/// The saved place that the user chose, by its place. Null: the place of the
/// phone. The app always starts with it.
class ChosenPlace extends Notifier<Place?> {
  @override
  Place? build() => null;

  /// Null: the place of the phone.
  void choose(Place? place) => state = place;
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
    : this(name: town.name, place: town.place, town: town.name);

  /// The name of the user, as "Home". It is the [town] at first.
  final String name;

  final Place place;

  /// The name of the town in geo.api.gouv.fr.
  final String town;

  @override
  int get hashCode => Object.hash(name, place, town);

  /// [name] is the new one. An empty name is the name of the [town].
  SavedPlace renamed(String name) => SavedPlace(
    name: name.trim().isEmpty ? town : name.trim(),
    place: place,
    town: town,
  );

  @override
  bool operator ==(Object other) =>
      other is SavedPlace &&
      other.name == name &&
      other.place == place &&
      other.town == town;
}

/// The saved places, in the order of the user, in the private storage of the
/// app. They are private: never in a log or an error.
class SavedPlacesStore extends ChangeNotifier {
  SavedPlacesStore(this._settings);

  /// Its name in the storage. With another one, the user would lose the places.
  static const _name = SettingKey('saved_places');

  List<SavedPlace> _places = const [];

  final Settings _settings;

  List<SavedPlace> get places => _places;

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
  Future<void> move(int from, int to) async {
    final places = [..._places];
    places.insert(to, places.removeAt(from));
    await _save(places);
  }

  Future<void> remove(SavedPlace place) =>
      _save([..._places.where((saved) => saved.place != place.place)]);

  /// Gives [name] to [place]: see [SavedPlace.renamed].
  Future<void> rename(SavedPlace place, String name) => _save([
    for (final saved in _places)
      saved.place == place.place ? saved.renamed(name) : saved,
  ]);

  List<SavedPlace> _parsed(String? text) {
    if (text == null) return const [];
    try {
      return switch (jsonDecode(text)) {
        final List<Object?> items => [
          for (final item in items)
            if (item case {
              'latitude': final num latitude,
              'longitude': final num longitude,
              'name': final String name,
              'town': final String town,
            })
              SavedPlace(
                name: name,
                place: Place(
                  latitude: latitude.toDouble(),
                  longitude: longitude.toDouble(),
                ),
                town: town,
              ),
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
              'latitude': saved.place.latitude,
              'longitude': saved.place.longitude,
              'name': saved.name,
              'town': saved.town,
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
