/// The state of the app: the place, its rain forecast and its rain maps.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/retry.dart';

import 'place.dart';
import 'portal_key.dart';
import 'rain/arome.dart';
import 'rain/hourly_forecast.dart';
import 'rain/meteo_france_client.dart';
import 'rain/rain_forecast.dart';

/// The client of the rain maps. Null while no key is entered.
final aromeProvider = Provider<AromeClient?>(
  (ref) => switch (ref.watch(portalKeyProvider)) {
    final key? => AromeClient(ref.watch(httpClientProvider), key: key),
    null => null,
  },
);

/// The time now. Tests give a fixed time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The forecast of the next 48 hours.
final hourlyProvider = FutureProvider<HourlyForecast>((ref) async {
  final client = ref.watch(meteoFranceProvider);
  return client.hours(await ref.watch(placeProvider.future));
});

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// The tiles of the map, with the client of the app: a map that goes closes
/// a client of its own, and the next map has no tiles.
final mapTilesProvider = Provider<TileProvider>(
  (ref) => NetworkTileProvider(
    httpClient: RetryClient(ref.watch(httpClientProvider)),
  ),
);

final meteoFranceProvider = Provider<MeteoFranceClient>(
  (ref) => MeteoFranceClient(
    ref.watch(httpClientProvider),
    token: ref.watch(meteoFranceTokenProvider),
  ),
);

/// The token of the rain API. Tests give a fake one.
final meteoFranceTokenProvider = Provider<String>((ref) => meteoFranceAppToken);

final placeProvider = FutureProvider<Place>(
  (ref) => ref.watch(placeSourceProvider).current(),
);

final placeSourceProvider = Provider<PlaceSource>(
  (ref) => placeSourceFor(defaultTargetPlatform),
);

/// The key of the API portal of Météo-France, for the rain maps, read again
/// when the user changes it. Null while none is entered.
final portalKeyProvider = Provider<PortalKey?>((ref) {
  final store = ref.watch(portalKeyStoreProvider);
  void changed() => ref.invalidateSelf();
  store.addListener(changed);
  ref.onDispose(() => store.removeListener(changed));
  return store.key;
});

/// Météo-France refuses the key of the portal for a model: its map can show
/// no rain. False while it is not known, for example with no connection.
final portalKeyRefusedProvider = FutureProvider.family<bool, AromeModel>((
  ref,
  model,
) async {
  final client = ref.watch(aromeProvider);
  if (client == null) return false;
  return client.refusesKey(model, ref.watch(clockProvider)());
});

/// The stored key of the portal, read from the device before the start.
final portalKeyStoreProvider = Provider<PortalKeyStore>(
  (ref) => throw UnimplementedError('Given by main, after the key is read'),
);

/// The image of the rain at an address. While it loads again, and after an
/// error, its last image stays.
final rainImageProvider = FutureProvider.autoDispose.family<Uint8List, Uri>((
  ref,
  address,
) {
  // To the next reading: a map that comes back, after a scroll or another
  // view, does not load it again.
  ref.keepAlive();
  final client = ref.watch(aromeProvider);
  // The map asks for no image without a key: it was just removed.
  if (client == null) throw StateError('No key of the portal');
  return client.image(address);
});

/// The rain of the next hour.
final rainProvider = FutureProvider<RainForecast>((ref) async {
  final client = ref.watch(meteoFranceProvider);
  return client.rain(await ref.watch(placeProvider.future));
});

/// No retry: the user starts it, and a retry of the location permission
/// shows its question again.
Duration? noRetry(int retryCount, Object error) => null;
