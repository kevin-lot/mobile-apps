import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/place_name.dart';
import 'package:meteok/src/saved_places.dart';
import 'package:shared_storage/settings.dart';

import 'support/places.dart';

void main() {
  final bordeaux = SavedPlace(
    name: PlaceName('Bordeaux'),
    place: placeAt(latitude: 44.8624, longitude: -0.5848),
    town: TownName('Bordeaux'),
  );
  final lyon = SavedPlace(
    name: PlaceName('Lyon'),
    place: placeAt(latitude: 45.758, longitude: 4.835),
    town: TownName('Lyon'),
  );
  final paris = SavedPlace(
    name: PlaceName('Paris'),
    place: placeAt(latitude: 48.8589, longitude: 2.347),
    town: TownName('Paris'),
  );

  late MemorySettings settings;

  setUp(() => settings = MemorySettings());

  /// A new store, with the places of the storage.
  Future<List<SavedPlace>> reloaded() async {
    final store = SavedPlacesStore(settings);
    await store.load();
    return store.places;
  }

  test(
    'the places stay for the next start, in their order',
    () async {
      final store = SavedPlacesStore(settings);
      await store.add(bordeaux);
      await store.add(paris);
      expect(await reloaded(), [bordeaux, paris]);
    },
  );

  test(
    'a place that is already saved is not saved two times',
    () async {
      final store = SavedPlacesStore(settings);
      await store.add(bordeaux);
      await store.rename(bordeaux, PlaceName('Home'));
      await store.add(bordeaux);
      expect(
        store.places,
        [bordeaux.renamed(PlaceName('Home'))],
      );
    },
  );

  test(
    'a new name; an empty name is the name of the town',
    () async {
      final store = SavedPlacesStore(settings);
      await store.add(bordeaux);
      await store.rename(bordeaux, PlaceName.tryParse('  Home '));
      expect(store.places.single.name.value, 'Home');
      expect(
        store.places.single.town.value,
        'Bordeaux',
      );
      await store.rename(
        store.places.single,
        PlaceName.tryParse(' '),
      );
      expect(await reloaded(), [bordeaux]);
    },
  );

  test(
    'a move, to the index after the move',
    () async {
      final store = SavedPlacesStore(settings);
      for (final place in [bordeaux, lyon, paris]) {
        await store.add(place);
      }
      await store.move(from: 0, to: 2);
      expect(store.places, [lyon, paris, bordeaux]);
      await store.move(from: 2, to: 0);
      expect(
        await reloaded(),
        [bordeaux, lyon, paris],
      );
    },
  );

  test(
    'a removed place does not come back',
    () async {
      final store = SavedPlacesStore(settings);
      await store.add(bordeaux);
      await store.add(paris);
      await store.remove(bordeaux.renamed(PlaceName('Home')));
      expect(await reloaded(), [paris]);
    },
  );

  test(
    'the store tells each change',
    () async {
      final store = SavedPlacesStore(settings);
      var changes = 0;
      store.addListener(() => changes++);
      await store.add(bordeaux);
      await store.rename(bordeaux, PlaceName('Home'));
      await store.remove(bordeaux);
      expect(changes, 3);
    },
  );

  test(
    'a storage that it cannot read gives no place: the app starts',
    () async {
      for (final text in ['not json', '{"a":1}', '[{"name":"Home"}]']) {
        settings.values[const SettingKey('saved_places')] = text;
        expect(await reloaded(), isEmpty, reason: text);
      }
    },
  );

  test(
    'a stored place out of the map is dropped, the others stay',
    () async {
      await SavedPlacesStore(settings).add(lyon);
      const key = SettingKey('saved_places');
      final stored = '${settings.values[key]}';
      settings.values[key] = stored.replaceFirst(
        '[',
        '[{"latitude":200,"longitude":0,"name":"Home","town":"Lyon"},',
      );
      expect(await reloaded(), [lyon]);
    },
  );

  test(
    'a town gives its name to its place',
    () {
      final saved = SavedPlace.of(
        Town(
          department: DepartmentCode('33'),
          name: TownName('Bègles'),
          place: placeAt(latitude: 44.8, longitude: -0.54),
        ),
      );
      expect(saved.name.value, 'Bègles');
      expect(saved.town.value, 'Bègles');
      expect(
        saved.place,
        placeAt(latitude: 44.8, longitude: -0.54),
      );
    },
  );
}
