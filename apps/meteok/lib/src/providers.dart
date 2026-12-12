/// The state of the app: the place and its rain forecast.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'keys.dart';
import 'place.dart';
import 'rain/hourly_forecast.dart';
import 'rain/meteo_france_client.dart';
import 'rain/rain_forecast.dart';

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

/// The keys of Météo-France, read from the device before the start.
final keysProvider = Provider<MeteoFranceKeys>(
  (ref) => throw UnimplementedError('Given by main, after the keys are read'),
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

/// The key of the API portal of Météo-France, for the rain maps. Empty while
/// none is entered.
final portalKeyProvider = Provider<String>(
  (ref) => _key(ref, MeteoFranceKey.portal),
);

/// The rain of the next hour.
final rainProvider = FutureProvider<RainForecast>((ref) async {
  final client = ref.watch(meteoFranceProvider);
  return client.rain(await ref.watch(placeProvider.future));
});

/// No retry: the user starts it, and a retry of the location permission
/// shows its question again.
Duration? noRetry(int retryCount, Object error) => null;

/// The value of [key], read again when the user changes a key.
String _key(Ref ref, MeteoFranceKey key) {
  final keys = ref.watch(keysProvider);
  void changed() => ref.invalidateSelf();
  keys.addListener(changed);
  ref.onDispose(() => keys.removeListener(changed));
  return keys[key] ?? '';
}
