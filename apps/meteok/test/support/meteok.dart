/// Meteok, or one of its screens, with no network and no device.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/main.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/place_name.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/saved_places.dart';
import 'package:meteok/src/slow_loading.dart';
import 'package:meteok/src/ui/app_logo.dart';
import 'package:meteok/src/ui/base_map.dart';
import 'package:meteok/src/ui/map_frames.dart';
import 'package:meteok/src/ui/rain_colors.dart';
import 'package:meteok/src/ui/rain_words.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:meteok/src/ui/view_skeleton.dart';
import 'package:shared_app/providers.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_storage/settings.dart';
import 'package:shared_testing/language_choice.dart';
import 'package:shared_ui/app_theme.dart';

import '../blank_tiles.dart';
import '../forecasts.dart';
import '../grib_fixture.dart';
import '../places.dart';

/// A saved place, out of the place of the phone.
final home = SavedPlace(
  name: PlaceName('Home'),
  place: placeAt(latitude: 44.86, longitude: -0.58),
  town: TownName('Bordeaux'),
);

/// The gray wave on a map: its base or its layers load.
final Finder mapLoader = find.byType(MapSkeleton);

final DateTime now = firstStep.add(const Duration(minutes: 2));

/// The place of the phone.
final Place paris = placeAt(latitude: 48.86, longitude: 2.35);

/// The time on the map: it shows with the rain only.
final Finder rainTime = find.descendant(
  matching: find.byType(Text),
  of: find.byType(MapFrames),
);

late ui.FragmentProgram _rainProgram;

/// With [keys] or [rainbowKeys], a key comes from its store, as in the app.
/// With [animations], the icon never settles: use [pumpMoving].
/// With [screen], only this screen shows, with no way to it.
Widget app({
  bool animations = false,
  Future<vt.Style?> Function()? baseMap,
  DateTime Function()? clock,
  FutureOr<http.Response> Function()? hours,
  ApiKeyStore<PortalKey>? keys,
  FutureOr<http.Response> Function(http.Request) map = blankRain,
  http.Response Function()? minutes,
  http.Response Function()? names,
  Future<Place> Function()? place,
  SavedPlacesStore? places,
  String portalKey = '',
  List<num> rain = const [0, 0, 5, 5, 1, 0, 0, 0, 0],
  ApiKeyStore<RainbowKey>? rainbowKeys,
  Widget? screen,
  Settings? settings,
  bool slow = false,
  http.Response Function()? snapshot,
  FutureOr<http.Response> Function(http.Request) tiles = blankRain,
  http.Response Function()? towns,
}) {
  final stored = settings ?? MemorySettings();
  return ProviderScope(
    overrides: [
      clockProvider.overrideWithValue(clock ?? () => now),
      httpClientProvider.overrideWithValue(
        MockClient(
          (request) async => switch (request.url.pathSegments) {
            ['communes'] when request.url.queryParameters.containsKey('nom') =>
              towns?.call() ?? http.Response('[]', 200),
            ['communes'] => names?.call() ?? http.Response('[{"nom":"Paris"}]', 200),
            ['nowcast', ...] => minutes?.call() ?? http.Response(jsonEncode(minutesJson(rain)), 200),
            ['tiles', _, 'snapshot'] => snapshot?.call() ?? http.Response(jsonEncode(snapshotJson(firstStep)), 200),
            ['tiles', ...] => await tiles(request),
            ['weather', ...] => await (hours ?? fail('This test gives no hours'))(),
            _ => await map(request),
          },
        ),
      ),
      baseMapStyleProvider.overrideWith((ref) => baseMap?.call() ?? Future.value()),
      tileCacheProvider.overrideWithValue(const DisabledMapCachingProvider()),
      devicePlaceProvider.overrideWith(
        (ref) => place?.call() ?? Future.value(paris),
      ),
      if (keys == null) portalKeyProvider.overrideWithValue(PortalKey.tryParse(portalKey)),
      portalKeyStoreProvider.overrideWithValue(keys ?? ApiKeyStore.portal(MemorySecretStorage())),
      if (rainbowKeys == null) rainbowKeyProvider.overrideWithValue(RainbowKey.tryParse('a-rainbow-key')),
      rainProgramProvider.overrideWithValue(_rainProgram),
      rainbowKeyStoreProvider.overrideWithValue(rainbowKeys ?? ApiKeyStore.rainbow(MemorySecretStorage())),
      savedPlacesStoreProvider.overrideWithValue(places ?? SavedPlacesStore(stored)),
      slowLoadingProvider.overrideWith(() => SlowLoading(stored, slow)),
    ],
    retry: noRetry,
    child: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: !animations),
        child: switch (screen) {
          final screen? => MaterialApp(
            darkTheme: appTheme(
              brightness: Brightness.dark,
              seed: AppLogo.color,
            ),
            home: screen,
            localizationsDelegates: meteokTextsDelegates,
            theme: appTheme(
              brightness: Brightness.light,
              seed: AppLogo.color,
            ),
          ),
          null => const MeteokApp(),
        },
      ),
    ),
  );
}

/// The answer of the API for 48 hours with no rain, from the hour of now.
http.Response dryDays() {
  return http.Response(
    jsonEncode(
      hoursJson(
        List.filled(48, 0),
        start: RainPeriod.plus24.start(now),
      ),
    ),
    200,
  );
}

/// The step [index] of the loop of the map of now: the step of now is 3.
DateTime loopStep(int index) {
  return firstStep.add(Duration(minutes: 10 * (index - 3)));
}

/// The time of the step that the map shows.
Finder mapTime(DateTime step) {
  return find.descendant(
    matching: find.text(clock(step)),
    of: find.byType(MapFrames),
  );
}

/// Reads the forecast, then the images of the map. No time passes: the map
/// shows its first step.
Future<void> pumpMap(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    // The engine decodes the images out of the time of the test.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump();
  }
}

/// With the animations, the icon of the headline moves with no end:
/// pumpAndSettle would wait for it. One second ends all the others.
Future<void> pumpMoving(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// A store with [places] in it.
Future<SavedPlacesStore> saved(List<SavedPlace> places) async {
  final store = SavedPlacesStore(MemorySettings());
  for (final place in places) {
    await store.add(place);
  }
  return store;
}

/// The start of each file that uses [app]: a phone in portrait, and no image of
/// the other tests. A test can change the size.
void setUpMeteok() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    _rainProgram = await loadRainProgram();
  });
  setUp(() {
    // The settings read it.
    FakeLanguageChoice();
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    imageCache
      ..clear()
      ..clearLiveImages();
    binding.platformDispatcher.implicitView
      ?..devicePixelRatio = 1
      ..physicalSize = const Size(412, 915);
  });
  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView
      ?..resetDevicePixelRatio()
      ..resetPhysicalSize();
  });
}

/// The temperatures of AROME around the place: 12 °C everywhere.
http.Response temperatures(http.Request request) {
  return request.url.path.contains('/wcs/')
      ? http.Response.bytes(
          gribGrid(
            columns: 300,
            north: 50,
            rows: 300,
            step: 0.01,
            west: 1,
          ),
          200,
        )
      : blankRain(request);
}
