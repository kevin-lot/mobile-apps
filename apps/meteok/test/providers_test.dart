import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/rain/rain_forecast.dart';
import 'package:meteok/src/saved_places.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('the minutes do not wait for the hours', () async {
    var started = false;
    final container = ProviderContainer.test(
      overrides: [
        hoursProvider.overrideWith((_) => Completer<HourlyForecast>().future),
        rainProvider.overrideWith((_) {
          started = true;
          return Completer<RainForecast>().future;
        }),
      ],
    );
    container.listen(hourlyProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    expect(started, isTrue);
  });

  group('the place of the forecasts', () {
    const home = SavedPlace(
      name: 'Home',
      place: (latitude: 44.86, longitude: -0.58),
      town: 'Bordeaux',
    );
    const Place phone = (latitude: 48.86, longitude: 2.35);

    late SavedPlacesStore store;
    late int asked;
    late ProviderContainer container;

    setUp(() async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      store = SavedPlacesStore();
      await store.add(home);
      asked = 0;
      container = ProviderContainer.test(
        overrides: [
          placeSourceProvider.overrideWithValue(
            _CountedPlace(phone, () => asked++),
          ),
          savedPlacesStoreProvider.overrideWithValue(store),
        ],
      );
    });

    test('at the start, the place of the phone', () async {
      expect(await container.read(placeProvider.future), phone);
      expect(container.read(shownPlaceProvider), isNull);
    });

    test('a saved place: the phone is not asked', () async {
      container.read(chosenPlaceProvider.notifier).choose(home.place);
      expect(await container.read(placeProvider.future), home.place);
      expect(asked, 0);
    });

    test('a new name keeps the place', () async {
      container.read(chosenPlaceProvider.notifier).choose(home.place);
      await store.rename(home, 'Work');
      expect(container.read(shownPlaceProvider)?.name, 'Work');
      expect(await container.read(placeProvider.future), home.place);
    });

    test('the chosen place is removed: the place of the phone', () async {
      container.read(chosenPlaceProvider.notifier).choose(home.place);
      expect(await container.read(placeProvider.future), home.place);
      await store.remove(home);
      expect(container.read(shownPlaceProvider), isNull);
      expect(await container.read(placeProvider.future), phone);
    });
  });
}

/// The [place] of the phone; [onAsk] counts the requests.
final class _CountedPlace implements PlaceSource {
  const _CountedPlace(this.place, this.onAsk);

  final VoidCallback onAsk;

  final Place place;

  @override
  Future<Place> current() async {
    onAsk();
    return place;
  }
}
