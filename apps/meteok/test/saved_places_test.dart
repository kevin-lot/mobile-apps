import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/place_name.dart';
import 'package:meteok/src/saved_places.dart';
import 'package:shared_storage/settings.dart';

void main() {
  const bordeaux = SavedPlace(
    name: 'Bordeaux',
    place: Place(latitude: 44.8624, longitude: -0.5848),
    town: 'Bordeaux',
  );
  const lyon = SavedPlace(
    name: 'Lyon',
    place: Place(latitude: 45.758, longitude: 4.835),
    town: 'Lyon',
  );
  const paris = SavedPlace(
    name: 'Paris',
    place: Place(latitude: 48.8589, longitude: 2.347),
    town: 'Paris',
  );

  late MemorySettings settings;

  setUp(() => settings = MemorySettings());

  /// A new store, with the places of the storage.
  Future<List<SavedPlace>> reloaded() async {
    final store = SavedPlacesStore(settings);
    await store.load();
    return store.places;
  }

  test('the places stay for the next start, in their order', () async {
    final store = SavedPlacesStore(settings);
    await store.add(bordeaux);
    await store.add(paris);
    expect(await reloaded(), [bordeaux, paris]);
  });

  test('a place that is already saved is not saved two times', () async {
    final store = SavedPlacesStore(settings);
    await store.add(bordeaux);
    await store.rename(bordeaux, 'Home');
    await store.add(bordeaux);
    expect(store.places, [bordeaux.renamed('Home')]);
  });

  test('a new name; an empty name is the name of the town', () async {
    final store = SavedPlacesStore(settings);
    await store.add(bordeaux);
    await store.rename(bordeaux, '  Home ');
    expect(store.places.single.name, 'Home');
    expect(store.places.single.town, 'Bordeaux');
    await store.rename(store.places.single, ' ');
    expect(await reloaded(), [bordeaux]);
  });

  test('a move, to the index after the move', () async {
    final store = SavedPlacesStore(settings);
    for (final place in [bordeaux, lyon, paris]) {
      await store.add(place);
    }
    await store.move(0, 2);
    expect(store.places, [lyon, paris, bordeaux]);
    await store.move(2, 0);
    expect(await reloaded(), [bordeaux, lyon, paris]);
  });

  test('a removed place does not come back', () async {
    final store = SavedPlacesStore(settings);
    await store.add(bordeaux);
    await store.add(paris);
    await store.remove(bordeaux.renamed('Home'));
    expect(await reloaded(), [paris]);
  });

  test('the store tells each change', () async {
    final store = SavedPlacesStore(settings);
    var changes = 0;
    store.addListener(() => changes++);
    await store.add(bordeaux);
    await store.rename(bordeaux, 'Home');
    await store.remove(bordeaux);
    expect(changes, 3);
  });

  test(
    'a storage that it cannot read gives no place: the app starts',
    () async {
      for (final text in ['not json', '{"a":1}', '[{"name":"Home"}]']) {
        settings.values[const SettingKey('saved_places')] = text;
        expect(await reloaded(), isEmpty, reason: text);
      }
    },
  );

  test('a town gives its name to its place', () {
    final saved = SavedPlace.of(
      Town(
        department: '33',
        name: 'Bègles',
        place: Place(latitude: 44.8, longitude: -0.54),
      ),
    );
    expect(saved.name, 'Bègles');
    expect(saved.town, 'Bègles');
    expect(saved.place, Place(latitude: 44.8, longitude: -0.54));
  });
}
