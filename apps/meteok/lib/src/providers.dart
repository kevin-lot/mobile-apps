/// The state of the app: the place, its forecasts, its maps and the settings.
library;

import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_app/providers.dart';
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

import 'api_key.dart';
import 'place.dart';
import 'place_name.dart';
import 'rain/arome.dart';
import 'rain/hourly_forecast.dart';
import 'rain/rain_forecast.dart';
import 'rain/rain_tile_client.dart';
import 'rain/rainbow_client.dart';
import 'rain/source_failure.dart';
import 'saved_places.dart';
import 'slow_loading.dart';
import 'temperature/grib.dart';
import 'temperature/temperature_client.dart';

/// The [data] of a forecast, and the saved place that the user chose when the
/// app read it. Null: the place of the phone.
extension type const PlaceData<T extends Object>._(
  ({T data, Place? saved}) _value,
) implements Object {
  const PlaceData({
    required T data,
    required Place? saved,
  }) : this._((data: data, saved: saved));

  T get data {
    return _value.data;
  }

  Place? get saved {
    return _value.saved;
  }
}

/// The grid of [model] that a map asks for.
extension type const TemperatureGridRequest._(
  ({TemperatureModel model, DateTime time, GridZone zone}) _value,
) {
  const TemperatureGridRequest({
    required TemperatureModel model,
    required DateTime time,
    required GridZone zone,
  }) : this._((model: model, time: time, zone: zone));

  TemperatureModel get model {
    return _value.model;
  }

  DateTime get time {
    return _value.time;
  }

  GridZone get zone {
    return _value.zone;
  }
}

/// The temperatures of the next hour, and the time of their reading.
extension type const TemperatureReading._(
  ({List<Temperature> steps, DateTime updated}) _value,
) implements Object {
  const TemperatureReading({
    required List<Temperature> steps,
    required DateTime updated,
  }) : this._((steps: steps, updated: updated));

  List<Temperature> get steps {
    return _value.steps;
  }

  DateTime get updated {
    return _value.updated;
  }
}

/// The client of the rain maps. Null while no key is entered.
final aromeProvider = Provider<AromeClient?>(
  (ref) => switch (ref.watch(portalKeyProvider)) {
    final key? => AromeClient(ref.watch(httpClientProvider), key: key),
    null => null,
  },
);

/// The saved place that the user chose: see [ChosenPlace].
final chosenPlaceProvider = NotifierProvider<ChosenPlace, Place?>(ChosenPlace.new);

/// The time now. Tests give a fixed time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The place of the phone.
final devicePlaceProvider = FutureProvider<Place>((ref) async => valueOrThrow(await currentPlace()));

/// The forecast of the next 48 hours, with the minutes in its first hours.
final hourlyProvider = FutureProvider<PlaceData<HourlyForecast>>((ref) async {
  final saved = _saved(ref);
  // The two start together. An error of the hours comes first.
  final minutes = ref.watch(rainProvider.future)..ignore();
  final hours = await ref.watch(hoursProvider.future);
  try {
    final rain = await minutes;
    return PlaceData(
      data: hours.withMinutes(rain.data.minutes),
      saved: saved,
    );
  } on SourceFailure {
    // Without the minutes, the hours are still a forecast.
    return PlaceData(data: hours, saved: saved);
  }
});

/// The next 48 hours, as Rainbow gives them.
final hoursProvider = FutureProvider<HourlyForecast>((ref) async {
  final client = _rainbow(ref);
  final place = roundedPlace(await ref.watch(placeProvider.future));
  return valueOrThrow(await client.hours(place));
});

final httpClientProvider = Provider<http.Client>((ref) {
  final client = newHttpClient(timeout: sourceTimeout);
  ref.onDispose(client.close);
  return client;
});

/// The temperatures of the next hour, each 15 minutes, from AROME-PI.
final nextHourTemperaturesProvider = FutureProvider<PlaceData<TemperatureReading>>((ref) async {
  final client = _temperatures(ref);
  final saved = _saved(ref);
  final place = roundedPlace(await ref.watch(placeProvider.future));
  final now = ref.watch(clockProvider)();
  final steps = await client.at(
    TemperatureModel.aromePi,
    place,
    nextHourSteps(now),
  );
  return PlaceData(
    data: TemperatureReading(steps: valueOrThrow(steps), updated: now),
    saved: saved,
  );
});

/// The name of a place. Null outside France.
final placeNameProvider = FutureProvider.family<TownName?, Place>(
  (ref, place) async => valueOrThrow(await townOf(place, ref.watch(httpClientProvider))),
);

/// The place of the forecasts: the saved place that the user chose, or the
/// place of the phone.
final placeProvider = FutureProvider<Place>((ref) async {
  final saved = _saved(ref);
  if (saved != null) return saved;
  return ref.watch(devicePlaceProvider.future);
});

/// The key of the API portal of Météo-France, for the maps and the temperature
/// of now. Null while none is entered.
final portalKeyProvider = Provider<PortalKey?>((ref) => _keyOf(ref, portalKeyStoreProvider));

/// Météo-France refuses the key of the portal: the maps can show no rain.
/// False while it is not known, for example with no connection.
final portalKeyRefusedProvider = FutureProvider<bool>((ref) async {
  final client = ref.watch(aromeProvider);
  if (client == null) return false;
  return valueOrThrow(await client.refusesKey(ref.watch(clockProvider)()));
});

/// The stored key of the portal, read from the device before the start.
final portalKeyStoreProvider = Provider<ApiKeyStore<PortalKey>>(
  (ref) => throw UnimplementedError('Given by main, after the key is read'),
);

/// The key of Rainbow. Null while none is entered.
final rainbowKeyProvider = Provider<RainbowKey?>((ref) => _keyOf(ref, rainbowKeyStoreProvider));

/// The stored key of Rainbow, read from the device before the start.
final rainbowKeyStoreProvider = Provider<ApiKeyStore<RainbowKey>>(
  (ref) => throw UnimplementedError('Given by main, after the key is read'),
);

/// The client of the forecasts. Null while no key is entered.
final rainbowProvider = Provider<RainbowClient?>(
  (ref) => switch (ref.watch(rainbowKeyProvider)) {
    final key? => RainbowClient(ref.watch(httpClientProvider), key: key),
    null => null,
  },
);

/// The shader of the rain on the maps, loaded before the start.
final rainProgramProvider = Provider<ui.FragmentProgram>(
  (ref) => throw UnimplementedError('Given by main, after it is loaded'),
);

/// The rain of the next hour.
final rainProvider = FutureProvider<PlaceData<RainForecast>>((ref) async {
  final client = _rainbow(ref);
  final saved = _saved(ref);
  final place = await ref.watch(placeProvider.future);
  final snapshot = await ref.watch(snapshotProvider.future);
  final rain = await client.minutes(roundedPlace(place), snapshot: snapshot);
  return PlaceData(data: valueOrThrow(rain), saved: saved);
});

/// The client of the tiles of the rain.
final rainTileClientProvider = Provider<http.Client>((ref) => RainTileClient(ref.watch(tileClientProvider)));

/// The saved places, read again when the user changes them.
final savedPlacesProvider = Provider<List<SavedPlace>>(
  (ref) => _listened(
    ref,
    savedPlacesStoreProvider,
    (store) => store.places,
  ),
);

/// The stored places, read from the device before the start.
final savedPlacesStoreProvider = Provider<SavedPlacesStore>(
  (ref) => throw UnimplementedError('Given by main, after the places are read'),
);

/// The saved place of the forecasts, while it is still saved. Null: the place
/// of the phone.
final shownPlaceProvider = Provider<SavedPlace?>((ref) {
  final chosen = ref.watch(chosenPlaceProvider);
  if (chosen == null) return null;
  return ref.watch(savedPlacesProvider).where((saved) => saved.place == chosen).firstOrNull;
});

/// The setting "Slow loading". Main gives the stored value.
final slowLoadingProvider = NotifierProvider<SlowLoading, bool>(
  () => throw UnimplementedError('Given by main, after it is read'),
);

/// The last data of Rainbow.
final snapshotProvider = FutureProvider<RainbowSnapshot>((ref) async {
  final client = _rainbow(ref);
  return valueOrThrow(await client.snapshot());
});

/// The temperatures of a map: the grid of a model in a zone at a time. A grid
/// goes with its last map: a new step has a new grid.
final temperatureGridProvider = FutureProvider.autoDispose.family<TemperatureGrid, TemperatureGridRequest>((
  ref,
  request,
) async {
  final client = _temperatures(ref);
  return valueOrThrow(
    await client.grid(
      request.model,
      request.zone,
      request.time,
    ),
  );
});

/// The client of the temperatures. Null while no key of the portal is entered.
final temperatureProvider = Provider<TemperatureClient?>(
  (ref) => switch (ref.watch(portalKeyProvider)) {
    final key? => TemperatureClient(
      ref.watch(httpClientProvider),
      clock: ref.watch(clockProvider),
      key: key,
    ),
    null => null,
  },
);

/// The tiles on the disk, as long as their server permits it: flutter_map
/// reads and writes them.
final tileCacheProvider = Provider<MapCachingProvider>(
  (ref) => BuiltInMapCachingProvider.getOrCreateInstance(maxCacheSize: 100_000_000),
);

/// The client of the tiles of the rain of now.
final tileClientProvider = Provider<http.Client>((ref) => retryingClient(ref.watch(httpClientProvider)));

/// The towns of France for a name that the user searches.
final townsProvider = FutureProvider.autoDispose.family<List<Town>, String>(
  (ref, name) async => valueOrThrow(await searchTowns(name, ref.watch(httpClientProvider))),
);

/// Météo-France refused the key of now. An answer for the key before does not
/// count: a provider that reloads keeps it as its value.
bool isPortalKeyRefused(WidgetRef ref) {
  return switch (ref.watch(portalKeyRefusedProvider)) {
    AsyncData(:final value) => value,
    _ => false,
  };
}

/// Runs [onRead] after each new reading of the key. Not after the first one:
/// the maps load with it.
void listenPortalKey(
  WidgetRef ref,
  VoidCallback onRead,
) {
  ref.listen(
    portalKeyRefusedProvider,
    (old, next) {
      final isFirst = old == null || !old.hasValue && !old.hasError;
      if (!isFirst && !next.isLoading) onRead();
    },
  );
}

/// The key in a store, read again when the user changes it.
K? _keyOf<K extends ApiKey>(
  Ref ref,
  Provider<ApiKeyStore<K>> stored,
) {
  return _listened(ref, stored, (store) => store.key);
}

/// The [value] of a store, read again when the store changes.
T _listened<S extends ChangeNotifier, T>(
  Ref ref,
  Provider<S> stored,
  T Function(S store) value,
) {
  final store = ref.watch(stored);
  follow(ref, store);
  return value(store);
}

RainbowClient _rainbow(Ref ref) {
  return valueOrThrow(switch (ref.watch(rainbowProvider)) {
    final client? => Ok<RainbowClient, SourceFailure>(client),
    null => const Err(NoKey(.rainbow)),
  });
}

/// The saved place of the forecasts, without its name: a new name reads
/// nothing again.
Place? _saved(Ref ref) {
  return ref.watch(shownPlaceProvider.select((saved) => saved?.place));
}

TemperatureClient _temperatures(Ref ref) {
  return valueOrThrow(switch (ref.watch(temperatureProvider)) {
    final client? => Ok<TemperatureClient, SourceFailure>(client),
    null => const Err(NoKey(.portal)),
  });
}
