import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart' show AppBar;
import 'package:material_ui/material_ui.dart' show AppLifecycleState;
import 'package:material_ui/material_ui.dart' show BoxDecoration;
import 'package:material_ui/material_ui.dart' show Brightness;
import 'package:material_ui/material_ui.dart' show Builder;
import 'package:material_ui/material_ui.dart' show Center;
import 'package:material_ui/material_ui.dart' show Color;
import 'package:material_ui/material_ui.dart' show ColorFiltered;
import 'package:material_ui/material_ui.dart' show ColorScheme;
import 'package:material_ui/material_ui.dart' show Column;
import 'package:material_ui/material_ui.dart' show CustomPaint;
import 'package:material_ui/material_ui.dart' show DecoratedBox;
import 'package:material_ui/material_ui.dart' show FilledButton;
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:material_ui/material_ui.dart' show imageCache;
import 'package:material_ui/material_ui.dart' show LinearProgressIndicator;
import 'package:material_ui/material_ui.dart' show ListView;
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:material_ui/material_ui.dart' show Material;
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:material_ui/material_ui.dart' show MediaQuery;
import 'package:material_ui/material_ui.dart' show MediaQueryData;
import 'package:material_ui/material_ui.dart' show NavigationBar;
import 'package:material_ui/material_ui.dart' show PageController;
import 'package:material_ui/material_ui.dart' show PageView;
import 'package:material_ui/material_ui.dart' show Scaffold;
import 'package:material_ui/material_ui.dart' show SegmentedButton;
import 'package:material_ui/material_ui.dart' show Size;
import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:material_ui/material_ui.dart' show SwitchListTile;
import 'package:material_ui/material_ui.dart' show Text;
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:material_ui/material_ui.dart' show TickerMode;
import 'package:material_ui/material_ui.dart' show Tooltip;
import 'package:material_ui/material_ui.dart' show Widget;
import 'package:meteok/main.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/key_source.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/place_name.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/rain/arome.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/rain/rainbow_client.dart';
import 'package:meteok/src/saved_places.dart';
import 'package:meteok/src/slow_loading.dart';
import 'package:meteok/src/sun.dart';
import 'package:meteok/src/ui/app_logo.dart';
import 'package:meteok/src/ui/base_map.dart';
import 'package:meteok/src/ui/day_view.dart';
import 'package:meteok/src/ui/headline_icon.dart';
import 'package:meteok/src/ui/keys_screen.dart';
import 'package:meteok/src/ui/map_frames.dart';
import 'package:meteok/src/ui/mercator_overlay_image.dart';
import 'package:meteok/src/ui/place_search_screen.dart';
import 'package:meteok/src/ui/rain_colors.dart';
import 'package:meteok/src/ui/rain_map.dart';
import 'package:meteok/src/ui/rain_parts.dart';
import 'package:meteok/src/ui/rain_screen.dart';
import 'package:meteok/src/ui/rain_view.dart';
import 'package:meteok/src/ui/rain_words.dart';
import 'package:meteok/src/ui/settings_screen.dart';
import 'package:meteok/src/ui/temperature_map.dart';
import 'package:meteok/src/ui/temperature_view.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:meteok/src/ui/tips/tips_screen.dart';
import 'package:meteok/src/ui/view_buttons.dart';
import 'package:meteok/src/ui/view_skeleton.dart';
import 'package:shared_app/providers.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_storage/settings.dart';
import 'package:shared_testing/language_choice.dart';
import 'package:shared_testing/real_time.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/blinking_target.dart';
import 'package:shared_ui/content_message.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/setup_card.dart';
import 'package:shared_ui/spinning_refresh.dart';

import 'blank_tiles.dart';
import 'forecasts.dart';
import 'grib_fixture.dart';
import 'places.dart';

/// All the cards are at the top of the screen, above the forecast.
void expectAboveTheForecast(
  WidgetTester tester,
  Finder card,
) {
  expect(
    tester.getBottomLeft(card).dy,
    lessThan(tester.getTopLeft(find.byType(DayView)).dy),
  );
}

/// The page of the keys is open, and only the card of [source] blinks.
void expectTarget(KeySource source) {
  expect(find.byType(KeysScreen), findsOneWidget);
  final target = find.byType(BlinkingTarget);
  expect(target, findsOneWidget);
  expect(
    find.descendant(
      matching: find.text(source.label),
      of: target,
    ),
    findsOneWidget,
  );
}

/// The field of the key of [source], in the page of the keys.
Finder keyField(KeySource source) {
  return find.widgetWithText(TextField, '${source.label} key');
}

void main() {
  late ui.FragmentProgram rainProgram;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    rainProgram = await loadRainProgram();
  });

  final now = firstStep.add(const Duration(minutes: 2));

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

  /// The place of the time on [map], from the top left of its map.
  Offset timePlace(
    WidgetTester tester,
    Type map,
  ) {
    Finder inMap(Type type) {
      return find.descendant(
        matching: find.byType(type),
        of: find.byType(map),
      );
    }

    return tester.getTopLeft(inMap(MapTime)) - tester.getTopLeft(inMap(FlutterMap));
  }

  /// The times under the graph, from left to right.
  final graphTimes = find.descendant(
    matching: find.byType(Text),
    of: find.byType(GraphFrame),
  );

  /// The time on the map: it shows with the rain only.
  final rainTime = find.descendant(
    matching: find.byType(Text),
    of: find.byType(MapFrames),
  );

  late MemorySettings settings;

  setUp(() {
    settings = MemorySettings();
    // The settings read it.
    FakeLanguageChoice();
    // The images of the other tests.
    TestWidgetsFlutterBinding.ensureInitialized();
    imageCache
      ..clear()
      ..clearLiveImages();
    // A phone in portrait: the map is under the graph. A test can change it.
    TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView
      ?..devicePixelRatio = 1
      ..physicalSize = const Size(412, 915);
  });

  tearDown(() {
    TestWidgetsFlutterBinding.instance.platformDispatcher.implicitView
      ?..resetDevicePixelRatio()
      ..resetPhysicalSize();
  });

  /// The pages of the views, from left to right.
  final views = find.byKey(RainScreen.viewsKey);

  PageController pagesOf(WidgetTester tester) {
    return tester.widget<PageView>(views).controller ?? fail('The views have a controller');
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

  /// The logo in its disc, at the top of the screen: a reading runs.
  final loader = find.descendant(
    matching: find.byType(AppLogo),
    of: find.byType(SpinningRefresh),
  );

  /// The gray wave on a map: its base or its layers load.
  final mapLoader = find.byType(MapSkeleton);

  /// With [keys] or [rainbowKeys], a key comes from its store, as in the app.
  /// With [animations], the icon never settles: use [pumpMoving].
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
    bool slow = false,
    http.Response Function()? snapshot,
    FutureOr<http.Response> Function(http.Request) tiles = blankRain,
    http.Response Function()? towns,
  }) {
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
          (ref) =>
              place?.call() ??
              Future.value(
                placeAt(
                  latitude: 48.86,
                  longitude: 2.35,
                ),
              ),
        ),
        if (keys == null) portalKeyProvider.overrideWithValue(PortalKey.tryParse(portalKey)),
        portalKeyStoreProvider.overrideWithValue(keys ?? ApiKeyStore.portal(MemorySecretStorage())),
        if (rainbowKeys == null) rainbowKeyProvider.overrideWithValue(RainbowKey.tryParse('a-rainbow-key')),
        rainProgramProvider.overrideWithValue(rainProgram),
        rainbowKeyStoreProvider.overrideWithValue(rainbowKeys ?? ApiKeyStore.rainbow(MemorySecretStorage())),
        savedPlacesStoreProvider.overrideWithValue(places ?? SavedPlacesStore(settings)),
        slowLoadingProvider.overrideWith(() => SlowLoading(settings, slow)),
      ],
      retry: noRetry,
      child: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: !animations),
          child: const MeteokApp(),
        ),
      ),
    );
  }

  testWidgets(
    'the rain of the next hour: a sentence and a graph',
    (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(find.text('Paris'), findsOneWidget);
      // 5 minutes for each bar.
      expect(find.byType(RainBar), findsNWidgets(12));
    },
  );

  testWidgets(
    'a phone in French: the texts are in French',
    (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(
        find.text('Pluie dans 8 min'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Paramètres'));
      await tester.pumpAndSettle();
      expect(
        find.text('Langue du téléphone'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the graph of the next hour: its start and its end under it, and '
    'the steps that ended are paler',
    (tester) async {
      final later = firstStep.add(const Duration(minutes: 12));
      await tester.pumpWidget(app(clock: () => later));
      await tester.pumpAndSettle();
      final bars = find.byType(RainBar);
      final graph = tester.getRect(find.byType(GraphFrame));
      for (var i = 0; i < 12; i++) {
        final bar = tester.getRect(bars.at(i));
        expect(
          bar.left,
          moreOrLessEquals(graph.left + graph.width / 12 * i),
        );
        expect(
          bar.width,
          moreOrLessEquals(graph.width / 12),
        );
        expect(
          tester.widget<RainBar>(bars.at(i)).past,
          i < 2,
        );
      }
      expect(
        tester.widgetList<Text>(graphTimes).map((time) => time.data),
        [
          clock(firstStep),
          clock(stepStart(9)),
        ],
      );
      expect(
        tester.getTopLeft(graphTimes.first).dx,
        graph.left,
      );
      expect(
        tester.getTopRight(graphTimes.last).dx,
        moreOrLessEquals(graph.right),
      );
    },
  );

  testWidgets(
    'no rain: the sun or the moon, from the place and the time',
    (
      tester,
    ) async {
      final signs = <HeadlineSign>{};
      // Paris, then the other side of the world.
      for (final place in [
        placeAt(latitude: 48.86, longitude: 2.35),
        placeAt(latitude: -48.86, longitude: -177.65),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          app(
            hours: dryDays,
            place: () async => place,
            rain: List.filled(9, 0),
          ),
        );
        final expected = sunIsUp(place, now) ? HeadlineSign.dryDay : HeadlineSign.dryNight;
        for (final view in ['Now', '+24 h', '+48 h']) {
          await tester.tap(find.text(view));
          await tester.pumpAndSettle();
          final icon = tester.widget<HeadlineIcon>(find.byType(HeadlineIcon));
          expect(icon.sign, expected, reason: view);
          signs.add(icon.sign);
        }
      }
      expect(
        signs,
        {HeadlineSign.dryDay, HeadlineSign.dryNight},
      );
    },
  );

  testWidgets(
    'the design of the two apps: the theme, the bars, the tooltips',
    (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final root = tester.widget<MaterialApp>(find.byType(MaterialApp));
      for (final (theme, brightness) in [
        (root.theme, Brightness.light),
        (root.darkTheme, Brightness.dark),
      ]) {
        expect(
          theme,
          appTheme(
            brightness: brightness,
            seed: AppLogo.color,
          ),
        );
      }
      expect(
        tester.getSize(find.byType(NavigationBar)).height,
        bottomBarHeight,
      );

      final view = find
          .ancestor(
            matching: find.byType(Tooltip),
            of: find.text('+24 h'),
          )
          .last;
      final center = tester.getCenter(view);
      await tester.longPress(view);
      await tester.pumpAndSettle();
      // The label, then the tooltip above it.
      final words = find.text('+24 h');
      expect(words, findsNWidgets(2));
      final above = center.dy - (tooltips.verticalOffset ?? 0);
      expect(
        tester.getBottomLeft(words.last).dy,
        inInclusiveRange(above - 8, above),
      );
    },
  );

  testWidgets(
    'the bar at the bottom: now, +24 h and +48 h',
    (tester) async {
      final rain = List<num>.filled(48, 0);
      rain[24 + 8] = 0.3;
      rain[24 + 9] = 3;
      final start = RainPeriod.plus24.start(now);
      await tester.pumpWidget(
        app(
          hours: () => http.Response(
            jsonEncode(
              hoursJson(
                rain,
                start: start,
                temperatures: [for (var i = 0; i < 48; i++) i < 24 ? 12 : 2.6],
              ),
            ),
            200,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DayView), findsNothing);

      await tester.tap(find.text('+24 h'));
      await tester.pumpAndSettle();
      // The hours say dry, and the minutes say rain in 8 minutes.
      expect(
        find.text('Rain this hour'),
        findsOneWidget,
      );
      expect(find.text('3° / 12°'), findsOneWidget);
      expect(find.byType(DayView), findsOneWidget);
      RainView shown() {
        return tester.widget<RainMap>(find.byType(RainMap)).view;
      }

      expect(shown(), RainView.plus24);

      await tester.tap(find.text('+48 h'));
      await tester.pumpAndSettle();
      // From 14:32 to the hour that starts 32 hours after 14:00.
      expect(
        find.text('Rain in 31 h'),
        findsOneWidget,
      );
      expect(find.text('3° / 3°'), findsOneWidget);
      expect(shown(), RainView.plus48);

      await tester.tap(find.text('Now'));
      await tester.pumpAndSettle();
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(shown(), RainView.now);
    },
  );

  testWidgets(
    'no forecast by the minute: +24 h shows its hours',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          hours: dryDays,
          minutes: () => http.Response('', 500),
        ),
      );
      await tester.tap(find.text('+24 h'));
      await tester.pumpAndSettle();
      expect(
        find.text('No rain for 23 h'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsNothing);
    },
  );

  testWidgets(
    'a slide of the finger changes the view: the rain, then the temperature',
    (tester) async {
      await tester.pumpWidget(app(hours: dryDays));
      await tester.pumpAndSettle();
      ViewKind kind() {
        return tester.widget<SegmentedButton<ViewKind>>(find.byType(SegmentedButton<ViewKind>)).selected.single;
      }

      int selected() {
        return tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
      }

      Future<void> slide(double dx) async {
        await tester.fling(views, Offset(dx, 0), 1000);
        await tester.pumpAndSettle();
      }

      for (final (dx, kindNow, view) in [
        // The first view: nothing before it.
        (300.0, ViewKind.rain, RainView.now),
        (-300.0, ViewKind.rain, RainView.plus24),
        (-300.0, ViewKind.rain, RainView.plus48),
        (-300.0, ViewKind.temperature, RainView.now),
        (-300.0, ViewKind.temperature, RainView.plus24),
        (-300.0, ViewKind.temperature, RainView.plus48),
        // The last view: nothing after it.
        (-300.0, ViewKind.temperature, RainView.plus48),
        (300.0, ViewKind.temperature, RainView.plus24),
      ]) {
        await slide(dx);
        expect(kind(), kindNow);
        expect(selected(), view.index);
      }
    },
  );

  testWidgets(
    'a tap on the bar: the bar shows the end view at once',
    (
      tester,
    ) async {
      await tester.pumpWidget(app(animations: true, hours: dryDays));
      await pumpMoving(tester);
      final pages = pagesOf(tester);
      await tester.tap(find.text('+48 h'));
      // The page of +24 h passes by, while the bar stays on +48 h.
      final passed = <int?>{};
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        passed.add(pages.page?.round());
        expect(
          tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
          RainView.plus48.index,
        );
      }
      expect(passed, contains(RainView.plus24.index));
      await pumpMoving(tester);
      expect(pages.page, RainView.plus48.index);
    },
  );

  testWidgets(
    'a finger that stops the slide of a tap: the bar follows it',
    (
      tester,
    ) async {
      await tester.pumpWidget(app(animations: true, hours: dryDays));
      await pumpMoving(tester);
      final pages = pagesOf(tester);
      await tester.tap(find.text('+48 h'));
      while ((pages.page ?? 0) < 0.8) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      // The finger holds the pages near +24 h, then goes.
      final finger = await tester.startGesture(tester.getCenter(views));
      await tester.pump();
      await finger.up();
      await pumpMoving(tester);
      expect(pages.page, RainView.plus24.index);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        RainView.plus24.index,
      );
    },
  );

  testWidgets(
    'a view out of the screen does not read its forecast',
    (
      tester,
    ) async {
      var hours = 0;
      await tester.pumpWidget(
        app(
          hours: () {
            hours++;
            return dryDays();
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('+24 h'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Now'));
      await tester.pumpAndSettle();
      final read = hours;
      // The reading of each 5 minutes, on Now.
      await tester.pump(refreshPeriod);
      await tester.pumpAndSettle();
      expect(hours, read);
      // Back on +24 h, it reads it again.
      await tester.tap(find.text('+24 h'));
      await tester.pumpAndSettle();
      expect(hours, greaterThan(read));
    },
  );

  testWidgets(
    'with no animations, a tap on the bar jumps to the view',
    (
      tester,
    ) async {
      // The app of the tests has no animations.
      await tester.pumpWidget(app(hours: dryDays));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+48 h'));
      await tester.pump();
      final pages = pagesOf(tester);
      expect(pages.page, RainView.plus48.index);
    },
  );

  testWidgets(
    'the buttons at the top change the rain and the temperature',
    (
      tester,
    ) async {
      await tester.pumpWidget(app(hours: dryDays));
      await tester.pumpAndSettle();
      final pages = pagesOf(tester);
      for (final (button, page) in [
        ('+24 h', 1),
        // The period stays.
        ('Temperature', 4),
        ('+48 h', 5),
        ('Rain', 2),
        ('Now', 0),
      ]) {
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
        expect(pages.page, page, reason: button);
      }
    },
  );

  group(
    'temperature',
    () {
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

      Future<void> showTemperature(WidgetTester tester) async {
        await tester.tap(find.text('Temperature'));
        await tester.pumpAndSettle();
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pumpAndSettle();
      }

      testWidgets(
        'a refused key of Rainbow: +24 h has its card',
        (tester) async {
          await tester.pumpWidget(
            app(
              hours: () => http.Response('', 401),
              map: temperatures,
              portalKey: 'a-key',
              snapshot: () => http.Response('', 401),
            ),
          );
          await tester.pumpAndSettle();
          await showTemperature(tester);
          await tester.tap(find.text('+24 h'));
          await tester.pumpAndSettle();
          expect(
            find.text('Rainbow refused the API key.'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'a key with AROME and not AROME-PI: now has a card',
        (
          tester,
        ) async {
          await tester.pumpWidget(
            app(
              hours: dryDays,
              map: (request) => request.url.path.contains('/wcs/') ? http.Response('', 403) : blankRain(request),
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await showTemperature(tester);
          expect(
            find.text('Météo-France refused the API key for AROME-PI.'),
            findsOneWidget,
          );
          expect(find.text('Try again'), findsNothing);
        },
      );

      testWidgets(
        'now: the temperature of AROME-PI, each 15 minutes',
        (
          tester,
        ) async {
          final asked = <Uri>[];
          await tester.pumpWidget(
            app(
              hours: dryDays,
              map: (request) {
                asked.add(request.url);
                return temperatures(request);
              },
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          expect(asked, isEmpty);
          await showTemperature(tester);
          expect(find.text('12°'), findsWidgets);
          expect(
            tester.widgetList<Text>(graphTimes).map((time) => time.data),
            [
              for (var i = 0; i <= 4; i++) clock(firstStep.add(Duration(minutes: 15 * i))),
            ],
          );
          final wcs = [
            for (final ask in asked)
              if (ask.path.contains('/wcs/')) ask,
          ];
          // The graph asks for a few cells around the place, the map for more.
          bool small(Uri ask) {
            return ask.queryParametersAll['subset']?.any((part) => part.contains('.88')) ?? false;
          }

          expect(wcs.where(small), hasLength(5));
          // Now, then each 30 minutes to 3 hours.
          expect(
            {
              for (final ask in wcs)
                if (!small(ask)) ask.queryParametersAll['subset']?.first,
            },
            {
              for (var i = 0; i < 7; i++) 'time(${portalTime(firstStep.add(Duration(minutes: 30 * i)))})',
            },
          );
          expect(wcs, hasLength(12));
          expect(
            wcs.map((ask) => ask.path).toSet(),
            {
              '/public/aromepi/1.0/wcs/MF-NWP-HIGHRES-AROMEPI-001-FRANCE-WCS/GetCoverage',
            },
          );
          expect(
            find.byType(TemperatureMap),
            findsOneWidget,
          );
          expect(
            find.byType(TemperatureScale),
            findsOneWidget,
          );
          await pumpMap(tester);
          expect(
            timePlace(tester, TemperatureMap),
            const Offset(MapTime.left, MapTime.top),
          );
        },
      );

      testWidgets(
        '+24 h: the hours of Rainbow, the map of AROME',
        (
          tester,
        ) async {
          final asked = <Uri>[];
          await tester.pumpWidget(
            app(
              hours: () => http.Response(
                jsonEncode(
                  hoursJson(
                    List.filled(48, 0),
                    start: RainPeriod.plus24.start(now),
                    temperatures: [for (var i = 0; i < 48; i++) 4 + i % 10],
                  ),
                ),
                200,
              ),
              map: (request) {
                asked.add(request.url);
                return temperatures(request);
              },
              portalKey: 'a-key',
            ),
          );
          await tester.tap(find.text('+24 h'));
          await tester.pumpAndSettle();
          await showTemperature(tester);
          expect(find.text('4° to 13°'), findsOneWidget);
          final start = RainPeriod.plus24.start(now);
          expect(
            tester.widgetList<Text>(graphTimes).map((time) => time.data),
            [
              for (var i = 0; i <= 4; i++) clock(start.add(Duration(hours: 6 * i))),
            ],
          );
          final wcs = asked.where((ask) => ask.path.contains('/wcs/'));
          expect(
            wcs.map((ask) => ask.path).toSet(),
            {
              '/public/arome/1.0/wcs/MF-NWP-HIGHRES-AROME-0025-FRANCE-WCS/GetCoverage',
            },
          );
        },
      );

      testWidgets(
        'the first temperature of now: no logo at the top',
        (
          tester,
        ) async {
          final answer = Completer<void>();
          await tester.pumpWidget(
            app(
              hours: dryDays,
              map: (request) async {
                await answer.future;
                return temperatures(request);
              },
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Temperature'));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(
            find.byType(ViewSkeleton),
            findsOneWidget,
          );
          expect(loader, findsNothing);
          answer.complete();
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();
          expect(find.byType(ViewSkeleton), findsNothing);
        },
      );

      /// The time of a step of the map of now, on its request.
      bool isStep(
        http.Request request,
        int step,
      ) {
        return request.url.queryParametersAll['subset']?.contains(
              'time(${portalTime(firstStep.add(Duration(minutes: 30 * step)))})',
            ) ??
            false;
      }

      Future<void> showMovingMap(WidgetTester tester) async {
        await pumpMap(tester);
        await tester.tap(find.text('Temperature'));
        await pumpMoving(tester);
        await pumpMap(tester);
      }

      DateTime shownStep(int step) {
        return firstStep.add(Duration(minutes: 30 * step));
      }

      testWidgets(
        'the map of now: one step after the other, to 3 hours',
        (
          tester,
        ) async {
          await tester.pumpWidget(
            app(
              animations: true,
              map: temperatures,
              portalKey: 'a-key',
            ),
          );
          await showMovingMap(tester);
          final seen = <int>{};
          for (var i = 0; i < 7; i++) {
            final lines = tester.widget<MapProgress>(find.byType(MapProgress));
            expect((lines.count, lines.now), (7, 0));
            expect(
              mapTime(shownStep(lines.shown)),
              findsOneWidget,
            );
            seen.add(lines.shown);
            await tester.pump(MapFrames.stepTime);
          }
          expect(seen, {0, 1, 2, 3, 4, 5, 6});
        },
      );

      testWidgets(
        'a step with no grid: the loop goes over it, no problem',
        (
          tester,
        ) async {
          await tester.pumpWidget(
            app(
              animations: true,
              map: (request) => isStep(request, 5) ? http.Response('', 500) : temperatures(request),
              portalKey: 'a-key',
            ),
          );
          await showMovingMap(tester);
          final seen = <int>{};
          for (var i = 0; i < 7; i++) {
            final lines = tester.widget<MapProgress>(find.byType(MapProgress));
            seen.add(lines.shown);
            await tester.pump(MapFrames.stepTime);
          }
          expect(seen, {0, 1, 2, 3, 4, 6});
          expect(
            find.text('The temperature is not available now.'),
            findsNothing,
          );
          expect(mapLoader, findsNothing);
        },
      );

      testWidgets(
        'a new place: no step with the grid of the old one',
        (
          tester,
        ) async {
          var place = placeAt(latitude: 48.86, longitude: 2.35);
          var answer = Completer<void>()..complete();
          await tester.pumpWidget(
            app(
              animations: true,
              map: (request) async {
                if (!isStep(request, 0)) await answer.future;
                return temperatures(request);
              },
              place: () async => place,
              portalKey: 'a-key',
            ),
          );
          await showMovingMap(tester);
          Future<Set<int>> loop() async {
            final seen = <int>{};
            for (var i = 0; i < 7; i++) {
              seen.add(tester.widget<MapProgress>(find.byType(MapProgress)).shown);
              await tester.pump(MapFrames.stepTime);
            }
            return seen;
          }

          expect(await loop(), hasLength(7));
          place = placeAt(latitude: 44.84, longitude: -0.58);
          answer = Completer<void>();
          await tester.pump(refreshPeriod);
          await pumpMap(tester);
          // Only the first step has the grid of the new place.
          expect(await loop(), {0});
          answer.complete();
          await pumpMap(tester);
          expect(await loop(), hasLength(7));
        },
      );

      testWidgets(
        'new steps: the old grids stay until the new ones',
        (
          tester,
        ) async {
          var time = now;
          var answer = Completer<void>()..complete();
          await tester.pumpWidget(
            app(
              clock: () => time,
              map: (request) async {
                await answer.future;
                return temperatures(request);
              },
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await showTemperature(tester);
          await pumpMap(tester);
          final grid = find.descendant(
            matching: find.byType(CustomPaint),
            of: find.byType(TemperatureLayer),
          );
          expect(grid, findsOneWidget);
          answer = Completer<void>();
          time = now.add(const Duration(minutes: 15));
          await tester.pump(refreshPeriod);
          await pumpMap(tester);
          expect(grid, findsOneWidget);
          expect(mapLoader, findsNothing);
          answer.complete();
          await pumpMap(tester);
          await tester.pumpAndSettle();
          expect(grid, findsOneWidget);
        },
      );

      for (final (button, period) in [
        ('Now', RainView.now),
        ('+24 h', RainView.plus24),
        ('+48 h', RainView.plus48),
      ]) {
        testWidgets(
          '$button: a pull reads the graph and the map again',
          (
            tester,
          ) async {
            var answer = Completer<void>()..complete();
            final asked = <Uri>[];
            await tester.pumpWidget(
              app(
                hours: () => http.Response(
                  jsonEncode(
                    hoursJson(
                      List.filled(49, 0),
                      start: RainPeriod.plus24.start(now),
                      temperatures: List.filled(49, 8),
                    ),
                  ),
                  200,
                ),
                map: (request) async {
                  asked.add(request.url);
                  await answer.future;
                  return temperatures(request);
                },
                portalKey: 'a-key',
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text(button));
            await tester.pumpAndSettle();
            await showTemperature(tester);
            await pumpMap(tester);
            expect(
              find.byType(TemperatureView),
              findsOneWidget,
            );
            expect(mapLoader, findsNothing);
            answer = Completer<void>();
            asked.clear();
            await tester.fling(
              find.byType(TemperatureView),
              const Offset(0, 400),
              1000,
            );
            for (var i = 0; i < 5; i++) {
              await tester.pump(const Duration(milliseconds: 200));
            }
            final pages = pagesOf(tester);
            expect(pages.page, 3 + period.index);
            // The map waits for its own grid.
            expect(mapLoader, findsOneWidget);
            expect(
              asked.where((ask) => ask.path.contains('/wcs/')),
              isNotEmpty,
            );
            answer.complete();
            await pumpMap(tester);
            await tester.pumpAndSettle();
            await pumpMap(tester);
            expect(
              find.byType(TemperatureView),
              findsOneWidget,
            );
            expect(mapLoader, findsNothing);
            expect(loader, findsNothing);
          },
        );
      }

      testWidgets(
        'a pull on another view: the map of now reads again later',
        (
          tester,
        ) async {
          final asked = <Uri>[];
          await tester.pumpWidget(
            app(
              hours: () => http.Response(
                jsonEncode(
                  hoursJson(
                    List.filled(49, 0),
                    start: RainPeriod.plus24.start(now),
                    temperatures: List.filled(49, 8),
                  ),
                ),
                200,
              ),
              map: (request) async {
                asked.add(request.url);
                return temperatures(request);
              },
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await showTemperature(tester);
          await pumpMap(tester);
          await tester.tap(find.text('+24 h'));
          await tester.pumpAndSettle();
          await pumpMap(tester);
          await tester.fling(
            find.byType(TemperatureView),
            const Offset(0, 400),
            1000,
          );
          await tester.pumpAndSettle();
          await pumpMap(tester);
          asked.clear();
          await tester.tap(find.text('Now'));
          await tester.pumpAndSettle();
          await pumpMap(tester);
          expect(tester.takeException(), isNull);
          expect(
            asked.where((ask) => ask.path.contains('/wcs/')),
            isNotEmpty,
          );
          expect(mapLoader, findsNothing);
        },
      );

      testWidgets(
        'a moving line holds the place of the graph, the map waits',
        (
          tester,
        ) async {
          final answer = Completer<void>();
          await tester.pumpWidget(
            app(
              hours: dryDays,
              map: (request) async {
                await answer.future;
                return temperatures(request);
              },
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Temperature'));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          final skeleton = find.byWidgetPredicate(
            (widget) => widget is ViewSkeleton && widget.shape == GraphShape.line,
          );
          expect(skeleton, findsOneWidget);
          expect(
            find.bySemanticsLabel('Loading'),
            findsOneWidget,
          );
          // At its place under the moving line, under the loader of the map.
          final waiting = tester.getRect(find.byType(TemperatureMap));
          expect(mapLoader, findsOneWidget);
          answer.complete();
          // The engine draws the grid out of the time of the test.
          await pumpMap(tester);
          await tester.pumpAndSettle();
          expect(skeleton, findsNothing);
          expect(
            find.byType(TemperatureGraph),
            findsOneWidget,
          );
          expect(
            tester.getRect(find.byType(TemperatureMap)),
            waiting,
          );
          expect(mapLoader, findsNothing);
        },
      );

      testWidgets(
        'the map is at the same place under the rain and here',
        (
          tester,
        ) async {
          await tester.pumpWidget(
            app(
              hours: () => http.Response(
                jsonEncode(
                  hoursJson(
                    List.filled(48, 0),
                    start: RainPeriod.plus24.start(now),
                    temperatures: [for (var i = 0; i < 48; i++) 4 + i % 10],
                  ),
                ),
                200,
              ),
              map: temperatures,
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          for (final view in ['Now', '+24 h', '+48 h']) {
            await tester.tap(find.text(view));
            await tester.pumpAndSettle();
            final rain = tester.getRect(find.byType(RainMap));
            await showTemperature(tester);
            expect(
              tester.getRect(find.byType(TemperatureMap)),
              rain,
              reason: view,
            );
            await tester.tap(find.text('Rain'));
            await tester.pumpAndSettle();
          }
        },
      );

      testWidgets(
        'the map follows a new place',
        (tester) async {
          var place = placeAt(latitude: 48.86, longitude: 2.35);
          await tester.pumpWidget(
            app(
              hours: dryDays,
              map: temperatures,
              place: () async => place,
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await showTemperature(tester);
          await pumpMap(tester);
          MapCamera camera() {
            return MapCamera.of(tester.element(find.byType(TemperatureLayer)));
          }

          expect(
            camera().center.latitude,
            closeTo(48.86, 1e-6),
          );
          place = placeAt(latitude: 44.84, longitude: -0.58);
          await tester.pump(refreshPeriod);
          await tester.pumpAndSettle();
          expect(
            camera().center.latitude,
            closeTo(44.84, 1e-6),
          );
          expect(
            camera().center.longitude,
            closeTo(-0.58, 1e-6),
          );
        },
      );

      testWidgets(
        'a pull at a new place: the map waits for its new grid',
        (
          tester,
        ) async {
          var place = Future.value(
            placeAt(
              latitude: 48.86,
              longitude: 2.35,
            ),
          );
          var answer = Completer<void>()..complete();
          var forecast = Completer<void>()..complete();
          await tester.pumpWidget(
            app(
              hours: () async {
                await forecast.future;
                return http.Response(
                  jsonEncode(
                    hoursJson(
                      List.filled(49, 0),
                      start: RainPeriod.plus24.start(now),
                      temperatures: List.filled(49, 8),
                    ),
                  ),
                  200,
                );
              },
              map: (request) async {
                await answer.future;
                return temperatures(request);
              },
              place: () => place,
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('+24 h'));
          await tester.pumpAndSettle();
          await showTemperature(tester);
          await pumpMap(tester);
          expect(mapLoader, findsNothing);
          final moved = Completer<Place>();
          place = moved.future;
          forecast = Completer<void>();
          await tester.fling(
            find.byType(TemperatureView),
            const Offset(0, 400),
            1000,
          );
          // The grid of the old place comes before the new place.
          for (var i = 0; i < 5; i++) {
            await tester.pump(const Duration(milliseconds: 200));
          }
          await pumpMap(tester);
          answer = Completer<void>();
          moved.complete(
            placeAt(
              latitude: 44.84,
              longitude: -0.58,
            ),
          );
          await pumpMap(tester);
          forecast.complete();
          await pumpMap(tester);
          await tester.pump(const Duration(seconds: 1));
          expect(find.byType(ViewSkeleton), findsNothing);
          expect(mapLoader, findsOneWidget);
          answer.complete();
          await pumpMap(tester);
          await tester.pumpAndSettle();
          expect(mapLoader, findsNothing);
        },
      );

      testWidgets(
        'out of the zone of AROME: a map with no grid, no problem',
        (
          tester,
        ) async {
          var place = placeAt(latitude: 40.71, longitude: -74.01);
          var asked = 0;
          await tester.pumpWidget(
            app(
              hours: dryDays,
              map: (request) {
                if (request.url.path.contains('/wcs/')) asked++;
                return temperatures(request);
              },
              place: () async => place,
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('+24 h'));
          await tester.pumpAndSettle();
          await showTemperature(tester);
          await pumpMap(tester);
          final grid = find.descendant(
            matching: find.byType(CustomPaint),
            of: find.byType(TemperatureLayer),
          );
          const failed = 'The temperature is not available now.';
          expect(asked, 0);
          expect(
            find.byType(TemperatureLayer),
            findsOneWidget,
          );
          expect(mapLoader, findsNothing);
          expect(find.text(failed), findsNothing);
          expect(grid, findsNothing);

          place = placeAt(latitude: 48.86, longitude: 2.35);
          await tester.pump(refreshPeriod);
          await pumpMap(tester);
          await tester.pumpAndSettle();
          expect(asked, 1);
          expect(mapLoader, findsNothing);
          expect(grid, findsOneWidget);
        },
      );

      testWidgets(
        'out of the zone two times: the loader ends',
        (tester) async {
          final newYork = placeAt(latitude: 40.71, longitude: -74.01);
          var place = newYork;
          var answer = Completer<void>()..complete();
          await tester.pumpWidget(
            app(
              hours: dryDays,
              map: (request) async {
                // Not the test of the key.
                if (request.url.path.contains('/wcs/')) await answer.future;
                return temperatures(request);
              },
              place: () async => place,
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('+24 h'));
          await tester.pumpAndSettle();
          await showTemperature(tester);
          await pumpMap(tester);
          expect(mapLoader, findsNothing);

          place = placeAt(latitude: 48.86, longitude: 2.35);
          await tester.pump(refreshPeriod);
          await pumpMap(tester);
          expect(mapLoader, findsNothing);

          // The grid of Paris does not come before the next place.
          answer = Completer<void>();
          await tester.fling(
            find.byType(TemperatureMap),
            const Offset(0, 400),
            1000,
          );
          for (var i = 0; i < 5; i++) {
            await tester.pump(const Duration(milliseconds: 200));
          }
          await pumpMap(tester);
          expect(mapLoader, findsOneWidget);

          place = newYork;
          await tester.pump(refreshPeriod);
          await pumpMap(tester);
          await tester.pump(const Duration(seconds: 1));
          expect(mapLoader, findsNothing);
          answer.complete();
          await pumpMap(tester);
        },
      );

      testWidgets(
        'back in the zone after a pull: the loader waits',
        (
          tester,
        ) async {
          var place = placeAt(latitude: 40.71, longitude: -74.01);
          var answer = Completer<void>()..complete();
          await tester.pumpWidget(
            app(
              hours: dryDays,
              map: (request) async {
                if (request.url.path.contains('/wcs/')) await answer.future;
                return temperatures(request);
              },
              place: () async => place,
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('+24 h'));
          await tester.pumpAndSettle();
          await showTemperature(tester);
          await pumpMap(tester);
          expect(mapLoader, findsNothing);

          place = placeAt(latitude: 48.86, longitude: 2.35);
          answer = Completer<void>();
          await tester.fling(
            find.byType(TemperatureMap),
            const Offset(0, 400),
            1000,
          );
          for (var i = 0; i < 5; i++) {
            await tester.pump(const Duration(milliseconds: 200));
          }
          await pumpMap(tester);
          await tester.pump(const Duration(seconds: 1));
          expect(mapLoader, findsOneWidget);

          answer.complete();
          await pumpMap(tester);
          await tester.pumpAndSettle();
          expect(mapLoader, findsNothing);
        },
      );

      testWidgets(
        'a map that failed tries again with the forecast',
        (
          tester,
        ) async {
          var fails = true;
          // The map only: without a graph, the page shows no map.
          bool isMap(http.Request request) {
            return request.url.path.contains('/wcs/') &&
                !(request.url.queryParametersAll['subset']?.any((part) => part.contains('.88')) ?? false);
          }

          await tester.pumpWidget(
            app(
              hours: dryDays,
              map: (request) => fails && isMap(request) ? http.Response('', 500) : temperatures(request),
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await showTemperature(tester);
          const failed = 'The temperature is not available now.';
          expect(find.text(failed), findsOneWidget);
          fails = false;
          await tester.pump(refreshPeriod);
          await pumpMap(tester);
          expect(find.text(failed), findsNothing);
        },
      );

      for (final change in ['place', 'time']) {
        testWidgets(
          'a new $change with no grid: the old grid goes',
          (
            tester,
          ) async {
            var place = placeAt(latitude: 48.86, longitude: 2.35);
            var time = now;
            var fails = false;
            await tester.pumpWidget(
              app(
                clock: () => time,
                hours: dryDays,
                map: (request) =>
                    fails && request.url.path.contains('/wcs/') ? http.Response('', 500) : temperatures(request),
                place: () async => place,
                portalKey: 'a-key',
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(find.text('+24 h'));
            await tester.pumpAndSettle();
            await showTemperature(tester);
            await pumpMap(tester);
            final grid = find.descendant(
              matching: find.byType(CustomPaint),
              of: find.byType(TemperatureLayer),
            );
            const failed = 'The temperature is not available now.';
            expect(grid, findsOneWidget);
            expect(find.text(failed), findsNothing);

            fails = true;
            if (change == 'place') {
              place = placeAt(latitude: 44.84, longitude: -0.58);
            }
            if (change == 'time') time = now.add(const Duration(hours: 1));
            await tester.pump(refreshPeriod);
            await pumpMap(tester);
            expect(find.text(failed), findsOneWidget);
            expect(grid, findsNothing);

            fails = false;
            await tester.pump(refreshPeriod);
            await pumpMap(tester);
            expect(find.text(failed), findsNothing);
            expect(grid, findsOneWidget);
          },
        );
      }

      testWidgets(
        'a forecast with no temperature: a sentence',
        (tester) async {
          await tester.pumpWidget(app(hours: dryDays, portalKey: 'a-key'));
          await tester.tap(find.text('+24 h'));
          await tester.pumpAndSettle();
          await showTemperature(tester);
          expect(
            find.text('No temperature for these hours.'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'without the key of the portal: its card',
        (tester) async {
          await tester.pumpWidget(app(hours: dryDays));
          await tester.pumpAndSettle();
          await showTemperature(tester);
          expect(
            find.text('Enter the Météo-France API key to see the temperature.'),
            findsOneWidget,
          );
          expect(
            find.byType(TemperatureMap),
            findsNothing,
          );
        },
      );
    },
  );

  testWidgets(
    'a base map that failed loads again with the forecast',
    (
      tester,
    ) async {
      var readings = 0;
      await tester.pumpWidget(
        app(
          baseMap: () async {
            readings++;
            if (readings == 1) throw const SocketException('No network');
            return null;
          },
          hours: dryDays,
        ),
      );
      await tester.pumpAndSettle();
      expect(readings, 1);
      await tester.pump(refreshPeriod);
      await tester.pumpAndSettle();
      expect(readings, 2);
      // A style that loaded is kept.
      await tester.pump(refreshPeriod);
      await tester.pumpAndSettle();
      expect(readings, 2);
    },
  );

  testWidgets(
    'a map too small to show keeps its place in the tree',
    (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 250);
      await tester.pumpWidget(app(hours: dryDays));
      await tester.pumpAndSettle();
      expect(find.byType(RainMap), findsNothing);
      expect(
        find.byType(RainMap, skipOffstage: false),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'no view scrolls: the map is in the screen',
    (tester) async {
      await tester.pumpWidget(app(hours: dryDays));
      await tester.pumpAndSettle();
      expect(find.byType(ListView), findsNothing);
      final screen = tester.getRect(find.byType(Scaffold));
      expect(
        tester.getRect(find.byType(RainMap)).bottom,
        lessThanOrEqualTo(screen.bottom),
      );
    },
  );

  testWidgets(
    'the map is at the same place in each view',
    (tester) async {
      // The widths of a phone, with the text size of its settings.
      for (final (width, textScale) in [
        (412.0, 1.0),
        (360.0, 1.0),
        (360.0, 1.5),
      ]) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 915);
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final tops = <double>{};
        // Rain and no rain, with the name of the place and without it.
        for (final (rain, names, hours) in [
          (const [0, 0, 5, 5, 1, 0, 0, 0, 0], '[{"nom":"Paris"}]', 0),
          (List.filled(9, 0), '[]', 2),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            app(
              hours: () => http.Response(
                jsonEncode(
                  hoursJson(
                    List.filled(60, hours),
                    start: RainPeriod.plus24.start(now),
                  ),
                ),
                200,
              ),
              names: () => http.Response(names, 200),
              // No card of the key: it would be above the map.
              portalKey: 'a-portal-key',
              rain: rain,
            ),
          );
          await tester.pumpAndSettle();
          for (final view in ['Now', '+24 h', '+48 h']) {
            await tester.tap(find.text(view));
            await tester.pumpAndSettle();
            tops.add(tester.getTopLeft(find.byType(RainMap)).dy);
          }
        }
        expect(
          tops,
          hasLength(1),
          reason: '$width, text × $textScale',
        );
      }
    },
  );

  testWidgets(
    'a day that fails: its problem, and the next hour stays',
    (
      tester,
    ) async {
      var fails = true;
      await tester.pumpWidget(
        app(
          hours: () => fails ? http.Response('', 500) : dryDays(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('+48 h'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining("Can't get the forecast"),
        findsOneWidget,
      );
      fails = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('No rain'), findsOneWidget);
      await tester.tap(find.text('Now'));
      await tester.pumpAndSettle();
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'no name for the place: the forecast shows, and the app asks '
    'for the name again',
    (tester) async {
      var asked = 0;
      await tester.pumpWidget(
        app(
          names: () {
            asked++;
            return asked == 1 ? http.Response('', 500) : http.Response('[{"nom":"Paris"}]', 200);
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(find.text('Paris'), findsNothing);
      expect(
        find.text('Updated ${clock(firstStep)}'),
        findsOneWidget,
      );
      for (var i = 0; i < 2; i++) {
        await tester.pump(refreshPeriod);
        await tester.pumpAndSettle();
        expect(find.text('Paris'), findsOneWidget);
      }
      // The phone did not move: the name is known.
      expect(asked, 2);
    },
  );

  testWidgets(
    'the graph has a text for a screen reader',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp('^From .*moderate rain until')),
        findsOneWidget,
      );
      semantics.dispose();
    },
  );

  testWidgets(
    'a new reading fails: the problem above the old forecast',
    (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        app(
          place: () async {
            calls++;
            if (calls > 1) throw const LocationOff();
            return placeAt(latitude: 48.86, longitude: 2.35);
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(refreshPeriod);
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(
        find.textContaining('location of the phone is off'),
        findsOneWidget,
      );
      expect(find.text('Turn on'), findsOneWidget);
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'no position at a new reading: a new try above the forecast',
    (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        app(
          place: () async {
            calls++;
            if (calls == 2) throw const NoPosition();
            return placeAt(latitude: 48.86, longitude: 2.35);
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(refreshPeriod);
      await tester.pumpAndSettle();
      final problem = find.textContaining("Can't find where you are");
      final forecast = find.text('Rain in 8 min');
      expect(
        tester.getBottomLeft(find.text('Try again')).dy,
        lessThan(tester.getTopLeft(forecast).dy),
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(problem, findsNothing);
      expect(forecast, findsOneWidget);
    },
  );

  testWidgets(
    'the reading of each 5 minutes: the loader, over the forecast',
    (
      tester,
    ) async {
      var calls = 0;
      final second = Completer<Place>();
      await tester.pumpWidget(
        app(
          animations: true,
          place: () {
            calls++;
            return calls == 1
                ? Future.value(
                    placeAt(
                      latitude: 48.86,
                      longitude: 2.35,
                    ),
                  )
                : second.future;
          },
        ),
      );
      await pumpMoving(tester);
      expect(loader, findsNothing);
      await tester.pump(refreshPeriod);
      await tester.pump(const Duration(milliseconds: 100));
      expect(loader, findsOneWidget);
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(find.byType(ViewSkeleton), findsNothing);
      second.complete(
        placeAt(
          latitude: 48.86,
          longitude: 2.35,
        ),
      );
      await pumpMoving(tester);
      expect(loader, findsNothing);
    },
  );

  testWidgets(
    'on its side: the problem beside the cards, with its button',
    (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 412);
      await tester.pumpWidget(
        app(
          hours: dryDays,
          place: () async => throw const NoPosition(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('+24 h'));
      await tester.pumpAndSettle();
      expect(find.byType(SetupCard), findsNWidgets(2));
      expect(
        find.text('Try again').hitTestable(),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.byType(ContentMessage)).dx,
        greaterThanOrEqualTo(tester.getTopRight(find.byType(SetupCard).first).dx),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'on its side, with a large text: a pull on the problem reads '
    'again',
    (tester) async {
      tester.view.physicalSize = const Size(900, 412);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      var fails = true;
      await tester.pumpWidget(
        app(
          minutes: () => fails ? http.Response('', 500) : http.Response(jsonEncode(minutesJson([0, 0, 5])), 200),
        ),
      );
      await tester.pumpAndSettle();
      fails = false;
      final problem = find.textContaining("Can't get the forecast");
      await tester.fling(problem, const Offset(0, 300), 1000);
      await tester.pumpAndSettle();
      expect(problem, findsNothing);
    },
  );

  testWidgets(
    'on its side: the problem in the middle, and the map keeps its '
    'tiles',
    (tester) async {
      tester.view.physicalSize = const Size(900, 412);
      var fails = true;
      await tester.pumpWidget(
        app(
          minutes: () => fails ? http.Response('', 500) : http.Response(jsonEncode(minutesJson([0, 0, 5])), 200),
        ),
      );
      await tester.pumpAndSettle();
      final problem = find.textContaining("Can't get the forecast");
      expect(tester.getCenter(problem).dx, 450);
      expect(
        find.text('Try again').hitTestable(),
        findsOneWidget,
      );
      expect(find.byType(RainMap), findsNothing);
      final map = find.byType(RainMap, skipOffstage: false);
      final before = tester.element(map);

      fails = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(problem, findsNothing);
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(tester.element(map), same(before));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'try again after a problem: the wait shows',
    (tester) async {
      var calls = 0;
      final second = Completer<Place>();
      await tester.pumpWidget(
        app(
          animations: true,
          place: () {
            calls++;
            if (calls == 1) return Future.error(const NoPosition());
            return second.future;
          },
        ),
      );
      await pumpMoving(tester);
      expect(loader, findsNothing);
      expect(
        find.byIcon(Icons.location_off_outlined),
        findsOneWidget,
      );
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // The wait takes the place of the problem.
      expect(
        find.byType(ContentMessage),
        findsNothing,
      );
      expect(
        find.byType(ViewSkeleton),
        findsOneWidget,
      );
      expect(loader, findsOneWidget);
      expect(
        find.bySemanticsLabel('Updating'),
        findsOneWidget,
      );
      second.complete(
        placeAt(
          latitude: 48.86,
          longitude: 2.35,
        ),
      );
      await pumpMoving(tester);
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(loader, findsNothing);
    },
  );

  testWidgets(
    'the first wait: the graph and the map move, with no logo',
    (
      tester,
    ) async {
      final place = Completer<Place>();
      await tester.pumpWidget(
        app(
          animations: true,
          place: () => place.future,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.byType(ViewSkeleton),
        findsOneWidget,
      );
      expect(loader, findsNothing);
      final logo = find.descendant(
        matching: find.byType(AppLogo),
        of: find.byType(AppBar),
      );
      expect(logo, findsOneWidget);
      expect(tester.getCenter(logo).dx, lessThan(56));
      expect(
        find.bySemanticsLabel('Meteok'),
        findsWidgets,
      );
      place.complete(
        placeAt(
          latitude: 48.86,
          longitude: 2.35,
        ),
      );
      await pumpMoving(tester);
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(loader, findsNothing);
    },
  );

  testWidgets(
    'a pull: the same logo in a disc, until the reading ends',
    (
      tester,
    ) async {
      var calls = 0;
      final second = Completer<Place>();
      await tester.pumpWidget(
        app(
          animations: true,
          place: () {
            calls++;
            return calls == 1
                ? Future.value(
                    placeAt(
                      latitude: 48.86,
                      longitude: 2.35,
                    ),
                  )
                : second.future;
          },
        ),
      );
      await pumpMoving(tester);
      await tester.fling(
        find.text('Rain in 8 min'),
        const Offset(0, 400),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(loader, findsOneWidget);
      expect(
        tester.getSize(loader),
        const Size.square(SpinningRefresh.size),
      );
      final disc = tester.widget<Material>(
        find
            .ancestor(
              matching: find.byType(Material),
              of: loader,
            )
            .first,
      );
      expect(disc.color, AppLogo.color);
      expect(calls, 2);
      // The user asked: the graph and the map show their loader again.
      expect(
        find.byType(ViewSkeleton),
        findsOneWidget,
      );
      expect(mapLoader, findsOneWidget);
      second.complete(
        placeAt(
          latitude: 48.86,
          longitude: 2.35,
        ),
      );
      await pumpMoving(tester);
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(loader, findsNothing);
    },
  );

  testWidgets(
    'a dialog of Android does not read the place again',
    (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        app(
          place: () async {
            calls++;
            return placeAt(latitude: 48.86, longitude: 2.35);
          },
        ),
      );
      await tester.pumpAndSettle();
      final binding = tester.binding;
      // The permission dialog or the notification shade: inactive, then back.
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(calls, 1);
      // Back from the background: a new reading.
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(calls, 2);
    },
  );

  testWidgets(
    'in the background, the timers do not read the place',
    (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        app(
          place: () async {
            calls++;
            return placeAt(latitude: 48.86, longitude: 2.35);
          },
        ),
      );
      await tester.pumpAndSettle();
      final binding = tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(refreshPeriod * 3);
      expect(calls, 1);
      binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(calls, 2);
    },
  );

  testWidgets(
    'no rain at all: the dry sentence',
    (tester) async {
      await tester.pumpWidget(app(rain: List.filled(9, 0)));
      await tester.pumpAndSettle();
      expect(
        find.text('No rain for 58 min'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          // One node: the headline, then its time.
          RegExp(
            'No rain for 58 min\nuntil ${clock(stepStart(9))}',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.text(clock(stepStart(9))),
        findsWidgets,
      );
    },
  );

  testWidgets(
    'the permission refused for ever: the settings of the app',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          place: () => Future.error(const LocationRefused(forever: true)),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('needs your location'),
        findsOneWidget,
      );
      expect(
        find.text('Open settings'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsNothing);
    },
  );

  testWidgets(
    'the permission refused: its card asks for it again',
    (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        app(
          place: () async {
            calls++;
            if (calls == 1) throw const LocationRefused(forever: false);
            return placeAt(latitude: 48.86, longitude: 2.35);
          },
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Allow access'));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.byType(SetupCard), findsNothing);
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the location and the key are missing: the cards together',
    (
      tester,
    ) async {
      final keys = ApiKeyStore.rainbow(MemorySecretStorage());
      await tester.pumpWidget(
        app(
          place: () => Future.error(const LocationOff()),
          rainbowKeys: keys,
        ),
      );
      await tester.pumpAndSettle();
      // The location, a saved place in its place, and the key.
      expect(find.byType(SetupCard), findsNWidgets(3));
      expect(
        find.textContaining('location of the phone is off'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Enter the Rainbow API key'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsNothing);

      // A key that is set: its card goes, and the other stays.
      await keys.save('a-key');
      await tester.pumpAndSettle();
      expect(find.byType(SetupCard), findsNWidgets(2));
      expect(find.text('Turn on'), findsOneWidget);
    },
  );

  testWidgets(
    'try again asks for the place again',
    (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        app(
          place: () async {
            calls++;
            if (calls == 1) throw const NoPosition();
            return placeAt(latitude: 48.86, longitude: 2.35);
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining("Can't find where you are"),
        findsOneWidget,
      );
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the key of Rainbow: no forecast without it',
    (tester) async {
      final keys = ApiKeyStore.rainbow(MemorySecretStorage());
      await tester.pumpWidget(app(rainbowKeys: keys));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Enter the Rainbow API key'),
        findsOneWidget,
      );
      expect(find.byType(RainMap), findsNothing);
      await tester.tap(find.text('Enter the key'));
      await tester.pumpAndSettle();
      expectTarget(.rainbow);
      // One for each service with no key.
      expect(
        find.textContaining('encrypted'),
        findsNWidgets(2),
      );
      await tester.enterText(keyField(.rainbow), ' a-key ');
      await tapSave(tester, .rainbow);
      expect(keys.key?.value, 'a-key');
      expect(
        find.textContaining('encrypted'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SetupCard), findsNothing);
      await pumpMap(tester);
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(rainTime, findsOneWidget);
    },
  );

  testWidgets(
    'the key of the portal: Remove, and no more rain on the map',
    (
      tester,
    ) async {
      final keys = ApiKeyStore.portal(MemorySecretStorage());
      await keys.save('a-key');
      await tester.pumpWidget(app(hours: dryDays, keys: keys));
      await tester.tap(find.text('+24 h'));
      await tester.pumpAndSettle();
      await pumpMap(tester);
      expect(rainTime, findsOneWidget);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(
        find.text('Rainbow: set · Météo-France: set'),
        findsOneWidget,
      );
      await tester.tap(find.text('API keys'));
      await tester.pumpAndSettle();
      final remove = find.text('Remove').last;
      await tester.ensureVisible(remove);
      await tester.pumpAndSettle();
      await tester.tap(remove);
      await tester.pumpAndSettle();
      expect(
        find.text('Remove the key of Météo-France?'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(keys.key, isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.text('Rainbow: set · Météo-France: not set'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await pumpMap(tester);
      expect(rainTime, findsNothing);
      expect(find.byType(RainMap), findsOneWidget);
    },
  );

  testWidgets(
    'the map: under the graph, on the place, fixed',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final map = tester.widget<RainMap>(find.byType(RainMap));
      expect(
        map.place,
        placeAt(latitude: 48.86, longitude: 2.35),
      );
      expect(
        tester.getTopLeft(find.byType(RainMap)).dy,
        greaterThan(tester.getBottomLeft(find.byType(RainGraph)).dy),
      );
      final options = tester.widget<FlutterMap>(find.byType(FlutterMap)).options;
      expect(
        options.interactionOptions.flags,
        InteractiveFlag.none,
      );
    },
  );

  testWidgets(
    'the map: a loader until its rain is there, then its legend',
    (
      tester,
    ) async {
      final rain = Completer<void>();
      await tester.pumpWidget(
        app(
          tiles: (request) async {
            await rain.future;
            return blankRain(request);
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RainGraph), findsOneWidget);
      expect(mapLoader, findsOneWidget);
      expect(rainTime, findsNothing);
      rain.complete();
      await pumpMap(tester);
      await tester.pumpAndSettle();
      expect(mapLoader, findsNothing);
      expect(rainTime, findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(RainScale)).dy,
        greaterThan(tester.getBottomLeft(find.byType(FlutterMap)).dy),
      );
      expect(find.text('21 mm/h'), findsOneWidget);
    },
  );

  testWidgets(
    'slow loading: each animation stays 4 seconds',
    (tester) async {
      await tester.pumpWidget(
        app(
          // As a true reading: it takes more than one frame.
          place: () => Future.delayed(
            const Duration(milliseconds: 500),
            () => placeAt(latitude: 48.86, longitude: 2.35),
          ),
          slow: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await pumpMap(tester);
      await tester.pump(const Duration(milliseconds: 3400));
      expect(
        find.byType(ViewSkeleton),
        findsOneWidget,
      );
      expect(mapLoader, findsOneWidget);
      expect(loader, findsNothing);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(find.byType(ViewSkeleton), findsNothing);
      expect(mapLoader, findsNothing);
      expect(loader, findsNothing);
      // A new reading: the logo at the top, over the old forecast.
      await tester.pump(refreshPeriod - const Duration(milliseconds: 4600));
      await tester.pump(const Duration(milliseconds: 500));
      await pumpMap(tester);
      await tester.pump(const Duration(milliseconds: 2800));
      expect(loader, findsOneWidget);
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(find.byType(ViewSkeleton), findsNothing);
      expect(mapLoader, findsNothing);
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pumpAndSettle();
      expect(loader, findsNothing);
    },
  );

  testWidgets(
    'slow loading: a pull keeps the three animations 4 seconds',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          animations: true,
          // As a true reading: it takes more than one frame.
          place: () => Future.delayed(
            const Duration(milliseconds: 50),
            () => placeAt(latitude: 48.86, longitude: 2.35),
          ),
          slow: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await pumpMap(tester);
      await tester.pump(SlowLoading.shortest);
      await pumpMoving(tester);
      expect(loader, findsNothing);
      await tester.fling(
        find.text('Rain in 8 min'),
        const Offset(0, 400),
        1000,
      );
      await tester.pump();
      for (var i = 0; i < 7; i++) {
        await tester.pump(const Duration(milliseconds: 500));
        expect(loader, findsOneWidget, reason: '$i');
        expect(
          find.byType(ViewSkeleton),
          findsOneWidget,
          reason: '$i',
        );
        expect(mapLoader, findsOneWidget, reason: '$i');
      }
      await tester.pump(const Duration(seconds: 1));
      await pumpMoving(tester);
      expect(loader, findsNothing);
    },
  );

  testWidgets(
    'slow loading: a problem shows at once',
    (tester) async {
      await tester.pumpWidget(
        app(
          minutes: () => http.Response('', 500),
          slow: true,
        ),
      );
      await pumpMap(tester);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byType(ViewSkeleton), findsNothing);
      await tester.pump(SlowLoading.shortest);
    },
  );

  testWidgets(
    'slow loading: each view moves its graph the first time only',
    (
      tester,
    ) async {
      Future<void> show(String button) async {
        await tester.tap(find.text(button));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      await tester.pumpWidget(
        app(
          hours: () => http.Response(
            jsonEncode(
              hoursJson(
                List.filled(48, 0),
                start: RainPeriod.plus24.start(now),
                temperatures: [for (var i = 0; i < 48; i++) 4 + i % 10],
              ),
            ),
            200,
          ),
          slow: true,
        ),
      );
      await pumpMap(tester);
      await tester.pump(SlowLoading.shortest);
      await tester.tap(find.text('+24 h'));
      await pumpMap(tester);
      expect(
        find.byType(ViewSkeleton),
        findsOneWidget,
      );
      await tester.pump(SlowLoading.shortest);
      expect(find.byType(DayView), findsOneWidget);
      // Its data are there: they came with the rain.
      await show('Temperature');
      expect(
        find.byType(ViewSkeleton),
        findsOneWidget,
      );
      await tester.pump(SlowLoading.shortest);
      expect(
        find.byType(TemperatureView),
        findsOneWidget,
      );
      await show('Rain');
      expect(find.byType(DayView), findsOneWidget);
      expect(find.byType(ViewSkeleton), findsNothing);
      await show('Temperature');
      expect(
        find.byType(TemperatureView),
        findsOneWidget,
      );
      expect(find.byType(ViewSkeleton), findsNothing);
    },
  );

  testWidgets(
    'slow loading: a view that passes by keeps its 4 seconds',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          animations: true,
          hours: dryDays,
          slow: true,
        ),
      );
      await pumpMoving(tester);
      await tester.tap(find.text('+48 h'));
      await pumpMoving(tester);
      await tester.pump(const Duration(seconds: 6));
      await tester.tap(find.text('+24 h'));
      await pumpMoving(tester);
      expect(
        find.byType(ViewSkeleton),
        findsOneWidget,
      );
      expect(mapLoader, findsOneWidget);
      await tester.pump(SlowLoading.shortest);
      await pumpMoving(tester);
      expect(find.byType(DayView), findsOneWidget);
      expect(mapLoader, findsNothing);
    },
  );

  testWidgets(
    'slow loading: a temperature map that fails shows it at once',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          hours: dryDays,
          map: (_) => http.Response('', 500),
          portalKey: 'a-key',
          slow: true,
        ),
      );
      await pumpMap(tester);
      // Its graph comes from Rainbow: only the map fails.
      await tester.tap(find.text('+24 h'));
      await pumpMap(tester);
      await tester.tap(find.text('Temperature'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await pumpMap(tester);
      expect(
        find.text('The temperature is not available now.'),
        findsOneWidget,
      );
      expect(mapLoader, findsNothing);
      await tester.pump(SlowLoading.shortest);
    },
  );

  testWidgets(
    'a temperature that loads does not move out of the screen',
    (
      tester,
    ) async {
      final never = Completer<http.Response>();
      await tester.pumpWidget(
        app(
          animations: true,
          map: (_) => never.future,
          portalKey: 'a-key',
        ),
      );
      await pumpMoving(tester);
      await tester.tap(find.text('Temperature'));
      await pumpMoving(tester);
      final moving = find.byWidgetPredicate(
        (widget) => widget is ViewSkeleton && widget.shape == GraphShape.line,
        skipOffstage: false,
      );
      expect(moving, findsOneWidget);
      expect(
        TickerMode.valuesOf(tester.element(moving)).enabled,
        isTrue,
      );
      await tester.tap(find.text('Rain'));
      await pumpMoving(tester);
      expect(
        TickerMode.valuesOf(tester.element(moving)).enabled,
        isFalse,
      );
      never.complete(http.Response('', 500));
      await pumpMoving(tester);
    },
  );

  testWidgets(
    'the switch of the settings: off at first, then kept',
    (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      bool isOn() {
        return tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;
      }

      expect(isOn(), isFalse);
      await tester.tap(find.text('Slow loading'));
      await tester.pumpAndSettle();
      expect(isOn(), isTrue);
      expect(
        await SlowLoading.stored(settings),
        isTrue,
      );
    },
  );

  testWidgets(
    'the rain loads: moving bars at the place of the graph',
    (
      tester,
    ) async {
      final place = Completer<Place>();
      await tester.pumpWidget(app(place: () => place.future));
      await tester.pump(const Duration(milliseconds: 100));
      final skeleton = find.byWidgetPredicate((widget) => widget is ViewSkeleton && widget.shape == GraphShape.bars);
      expect(skeleton, findsOneWidget);
      final graph = tester.getRect(
        find.descendant(
          matching: find.byType(GraphFrame),
          of: skeleton,
        ),
      );
      place.complete(
        placeAt(
          latitude: 48.86,
          longitude: 2.35,
        ),
      );
      await tester.pumpAndSettle();
      expect(skeleton, findsNothing);
      expect(
        tester.getRect(find.byType(GraphFrame)),
        graph,
      );
    },
  );

  testWidgets(
    'a refused key of Rainbow: its card opens the settings',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          snapshot: () => http.Response('', 403),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Rainbow refused the API key'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsNothing);
      await tester.tap(find.text('Enter the key'));
      await tester.pumpAndSettle();
      expectTarget(.rainbow);
      // The refused key is set, and the steps to get a new one show.
      expect(find.text('Remove'), findsOneWidget);
      expect(
        find.textContaining('Start the free plan'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the button of the bar opens the settings',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(
        find.byType(SettingsScreen),
        findsOneWidget,
      );
      await tester.tap(find.text('Tips'));
      // Not pumpAndSettle: the animations never end.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(TipsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'no API key: no rain on the map, and a card for the key',
    (
      tester,
    ) async {
      await tester.pumpWidget(app(hours: dryDays));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Enter the Météo-France API key'),
        findsNothing,
      );
      await tester.tap(find.text('+24 h'));
      await tester.pumpAndSettle();
      await pumpMap(tester);
      expect(rainTime, findsNothing);
      expect(
        find.textContaining('Enter the Météo-France API key'),
        findsOne,
      );
      expectAboveTheForecast(tester, find.byType(SetupCard));
      expect(
        find.text('The rain on the map is not available now.'),
        findsOne,
      );
      final enter = find.text('Enter the key');
      await tester.ensureVisible(enter);
      await tester.pumpAndSettle();
      await tester.tap(enter);
      await tester.pumpAndSettle();
      expectTarget(.portal);
    },
  );

  testWidgets(
    'the rain of the next hour, one step after the other',
    (
      tester,
    ) async {
      final asked = <http.Request>[];
      await tester.pumpWidget(
        app(
          animations: true,
          tiles: (request) {
            asked.add(request);
            return blankRain(request);
          },
        ),
      );
      await pumpMap(tester);
      expect(
        asked.map((ask) => ask.headers[KeySource.rainbow.header]).toSet(),
        {
          'a-rainbow-key',
        },
      );
      final now = firstStep.millisecondsSinceEpoch ~/ 1000;
      expect(
        asked.map((ask) => ask.url.pathSegments.sublist(3, 5).join('/')).toSet(),
        {
          // What Rainbow saw, then its forecast.
          for (final past in [1800, 1200, 600, 0]) '${now - past}/0',
          for (final ahead in [600, 1200, 1800]) '$now/$ahead',
        },
      );
      expect(
        asked.any((ask) => '${ask.url}'.contains('a-rainbow')),
        isFalse,
      );
      expect(mapTime(loopStep(0)), findsOneWidget);
      await tester.pump(MapFrames.stepTime);
      expect(mapTime(loopStep(1)), findsOneWidget);
      await tester.pump(MapFrames.stepTime * 6);
      expect(mapTime(loopStep(0)), findsOneWidget);
    },
  );

  testWidgets(
    'the time is under its line, and never wider',
    (tester) async {
      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(textScaler: .linear(scale)),
              child: Center(
                child: SizedBox(
                  height: 200,
                  width: 328,
                  child: MapFrames(
                    frames: [
                      for (var i = 0; i < 7; i++)
                        MapFrame(
                          layer: const SizedBox(),
                          state: .ready,
                          time: loopStep(i),
                        ),
                    ],
                    now: 3,
                    view: RainView.now,
                  ),
                ),
              ),
            ),
            localizationsDelegates: meteokTextsDelegates,
          ),
        );
        Finder boxes(Type parent) {
          return find.descendant(
            matching: find.byType(DecoratedBox),
            of: find.byType(parent),
          );
        }

        expect(
          find.byIcon(Icons.schedule),
          findsNothing,
        );
        for (var i = 0; i < 7; i++) {
          final line = tester.getRect(boxes(MapProgress).at(i));
          final time = tester.getRect(boxes(StepTime));
          final text = tester.getRect(mapTime(loopStep(i)));
          expect(
            (time.left, time.right),
            (line.left, line.right),
          );
          expect(time.top, greaterThan(line.bottom));
          expect(
            text.left,
            greaterThanOrEqualTo(line.left),
          );
          expect(
            text.right,
            lessThanOrEqualTo(line.right),
          );
          await tester.pump(MapFrames.stepTime);
        }
        await tester.pumpWidget(const SizedBox());
      }
    },
  );

  testWidgets(
    'no animations: the rain of now only',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await pumpMap(tester);
      expect(mapTime(firstStep), findsOneWidget);
      await tester.pump(MapFrames.stepTime * 2);
      expect(mapTime(firstStep), findsOneWidget);
      expect(find.byType(MapProgress), findsNothing);
    },
  );

  testWidgets(
    'a refused API key: a card for the key',
    (tester) async {
      await tester.pumpWidget(
        app(
          hours: dryDays,
          map: (_) => http.Response('', 401),
          portalKey: 'an-old-key',
        ),
      );
      await tester.tap(find.text('+48 h'));
      await tester.pumpAndSettle();
      await pumpMap(tester);
      expect(rainTime, findsNothing);
      expect(
        find.text('Météo-France refused the API key for AROME.'),
        findsOneWidget,
      );
      expectAboveTheForecast(tester, find.byType(SetupCard));
      final enter = find.text('Enter the key');
      await tester.ensureVisible(enter);
      await tester.pumpAndSettle();
      await tester.tap(enter);
      await tester.pumpAndSettle();
      expectTarget(.portal);
    },
  );

  testWidgets(
    'in the background, the rain map does not change',
    (
      tester,
    ) async {
      await tester.pumpWidget(app(animations: true));
      await pumpMap(tester);
      final binding = tester.binding;
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(MapFrames.stepTime * 3);
      expect(mapTime(loopStep(0)), findsOneWidget);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(MapFrames.stepTime);
      expect(mapTime(loopStep(1)), findsOneWidget);
    },
  );

  testWidgets(
    'under the settings, the rain map does not change',
    (
      tester,
    ) async {
      await tester.pumpWidget(app(animations: true));
      await pumpMap(tester);
      await tester.tap(find.byTooltip('Settings'));
      await pumpMoving(tester);
      await tester.pump(MapFrames.stepTime * 3);
      await tester.pageBack();
      await pumpMoving(tester);
      expect(mapTime(loopStep(0)), findsOneWidget);
    },
  );

  testWidgets(
    'the phone moves: the map follows it',
    (tester) async {
      var place = placeAt(latitude: 48.86, longitude: 2.35);
      await tester.pumpWidget(app(place: () async => place));
      await tester.pumpAndSettle();
      place = placeAt(latitude: 45.76, longitude: 4.84);
      await tester.pump(refreshPeriod);
      await tester.pumpAndSettle();
      final camera = MapCamera.of(tester.element(find.byType(BaseMapLayer).first));
      expect(
        camera.center.latitude,
        closeTo(45.76, 0.01),
      );
      expect(
        camera.center.longitude,
        closeTo(4.84, 0.01),
      );
    },
  );

  testWidgets(
    'a new reading asks only for the tiles of new data',
    (
      tester,
    ) async {
      final asked = <String>[];
      var time = firstStep;
      var works = true;
      await tester.pumpWidget(
        app(
          snapshot: () => http.Response(jsonEncode(snapshotJson(time)), 200),
          tiles: (request) {
            asked.add(request.url.path);
            return works ? blankRain(request) : http.Response('', 500);
          },
        ),
      );
      Future<void> read() async {
        asked.clear();
        await tester.pump(refreshPeriod);
        await pumpMap(tester);
      }

      await pumpMap(tester);
      await tester.pump(MapFrames.stepTime * 2);
      final tiles = asked.length ~/ 7;
      expect(asked.toSet(), hasLength(tiles * 7));
      await read();
      expect(asked, isEmpty);

      time = firstStep.add(rainbowStep);
      works = false;
      await read();
      // The step of 10 minutes ahead is now seen, and the two others are new.
      expect(asked, hasLength(tiles * 3));
      expect(rainTime, findsOneWidget);
      expect(
        find.textContaining('not available'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'back after an hour: no tile of the old data',
    (tester) async {
      final asked = <String>[];
      var time = firstStep;
      await tester.pumpWidget(
        app(
          clock: () => time.add(const Duration(minutes: 2)),
          snapshot: () => http.Response(jsonEncode(snapshotJson(time)), 200),
          tiles: (request) {
            asked.add(request.url.path);
            return blankRain(request);
          },
        ),
      );
      await pumpMap(tester);
      final all = asked.length;
      asked.clear();
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      time = firstStep.add(const Duration(hours: 1));
      [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await pumpMap(tester);
      expect(mapTime(time), findsOneWidget);
      expect(asked, hasLength(all));
    },
  );

  testWidgets(
    'a closed connection is not dry weather',
    (tester) async {
      await tester.pumpWidget(
        app(
          tiles: (_) => throw http.ClientException('Connection closed'),
        ),
      );
      await pumpMap(tester);
      // The new tries of the client.
      await tester.pump(const Duration(seconds: 5));
      await pumpMap(tester);
      expect(rainTime, findsNothing);
      expect(
        find.textContaining('not available now'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a tile that left the map does not stop its step',
    (
      tester,
    ) async {
      var place = placeAt(latitude: 48.86, longitude: 2.35);
      var moved = false;
      final oldTiles = <String>{};
      await tester.pumpWidget(
        app(
          place: () async => place,
          tiles: (request) {
            // The tile of the old place never loads.
            final tile = request.url.pathSegments.skip(5).join('/');
            if (!moved) oldTiles.add(tile);
            return oldTiles.contains(tile) ? http.Response('', 404) : blankRain(request);
          },
        ),
      );
      await pumpMap(tester);
      expect(rainTime, findsNothing);
      place = placeAt(latitude: 43.3, longitude: -11);
      moved = true;
      await tester.pump(refreshPeriod);
      await pumpMap(tester);
      expect(mapTime(loopStep(3)), findsOneWidget);
    },
  );

  testWidgets(
    'an image that another one replaced does not count',
    (
      tester,
    ) async {
      final old = Completer<void>();
      var time = firstStep;
      await tester.pumpWidget(
        app(
          snapshot: () => http.Response(jsonEncode(snapshotJson(time)), 200),
          tiles: (request) async {
            if (time != firstStep) return http.Response('', 404);
            await old.future;
            return blankRain(request);
          },
        ),
      );
      await pumpMap(tester);
      time = firstStep.add(rainbowStep);
      await tester.pump(refreshPeriod);
      await pumpMap(tester);
      old.complete();
      await pumpMap(tester);
      final frames = tester.widget<MapFrames>(find.byType(MapFrames)).frames;
      // The steps ahead have a new address: the old image is not on the map.
      expect(frames.last.isReady, isFalse);
      expect(frames.first.isReady, isTrue);
    },
  );

  testWidgets(
    'a map that comes back does not load the rain again',
    (
      tester,
    ) async {
      var images = 0;
      await tester.pumpWidget(
        app(
          tiles: (request) {
            images++;
            return blankRain(request);
          },
        ),
      );
      await pumpMap(tester);
      expect(rainTime, findsOneWidget);
      final loaded = images;
      await tester.tap(find.text('Temperature'));
      await pumpMap(tester);
      await tester.tap(find.text('Rain'));
      await pumpMap(tester);
      expect(rainTime, findsOneWidget);
      expect(images, loaded);
    },
  );

  testWidgets(
    'the temperature and back: the same map of the rain',
    (
      tester,
    ) async {
      await tester.pumpWidget(app(hours: dryDays));
      await pumpMap(tester);
      await tester.pumpAndSettle();
      final map = tester.state(find.byType(RainMap));
      await tester.tap(find.text('Temperature'));
      await tester.pumpAndSettle();
      expect(find.byType(RainMap), findsNothing);
      await tester.tap(find.text('Rain'));
      await tester.pumpAndSettle();
      expect(
        tester.state(find.byType(RainMap)),
        same(map),
      );
      expect(mapLoader, findsNothing);
    },
  );

  testWidgets(
    'a map with no width does not fail',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(() => now),
            httpClientProvider.overrideWithValue(
              MockClient(
                (request) async => blankRain(request),
              ),
            ),
            baseMapStyleProvider.overrideWith((ref) async => null),
            tileCacheProvider.overrideWithValue(const DisabledMapCachingProvider()),
            rainProgramProvider.overrideWithValue(rainProgram),
            rainbowKeyProvider.overrideWithValue(RainbowKey.tryParse('a-key')),
            slowLoadingProvider.overrideWith(() => SlowLoading(settings)),
          ],
          retry: noRetry,
          child: MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 0,
                child: RainMap(place: bordeaux, view: .now),
              ),
            ),
            localizationsDelegates: meteokTextsDelegates,
          ),
        ),
      );
      await pumpMap(tester);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a step with no image: the loop goes over it, its line stays',
    (
      tester,
    ) async {
      final missing = loopStep(1);
      await tester.pumpWidget(
        app(
          animations: true,
          tiles: (request) => request.url.pathSegments[3] == '${missing.millisecondsSinceEpoch ~/ 1000}'
              ? http.Response('', 500)
              : blankRain(request),
        ),
      );
      await pumpMap(tester);
      expect(mapTime(loopStep(0)), findsOneWidget);
      await tester.pump(MapFrames.stepTime);
      expect(mapTime(missing), findsNothing);
      expect(mapTime(loopStep(2)), findsOneWidget);
      final lines = tester.widget<MapProgress>(find.byType(MapProgress));
      expect((lines.count, lines.shown), (7, 2));
      expect(
        find.textContaining('not available'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'no image at all: a line under the map, not dry weather',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          tiles: (_) => http.Response('', 500),
        ),
      );
      // The new tries of the client.
      await tester.pump(const Duration(seconds: 5));
      await pumpMap(tester);
      expect(rainTime, findsNothing);
      expect(
        find.textContaining('not available now'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'dark mode: the colors of the map do not change',
    (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.byType(BaseMapLayer), findsWidgets);
      expect(
        find.ancestor(
          matching: find.byType(ColorFiltered),
          of: find.byType(BaseMapLayer).first,
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'the sources are in the settings, not on the map',
    (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.textContaining('IGN'), findsNothing);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Plan IGN'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Powered by Rainbow.ai'),
        findsOneWidget,
      );
      expect(
        find.textContaining('OpenStreetMap contributors'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a new key with no network: not refused',
    (tester) async {
      final keys = ApiKeyStore.portal(MemorySecretStorage());
      await keys.save('an-old-key');
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            httpClientProvider.overrideWithValue(
              MockClient(
                (request) async {
                  if (request.headers['apikey'] == 'an-old-key') {
                    return http.Response('', 401);
                  }
                  throw http.ClientException('No network');
                },
              ),
            ),
            baseMapStyleProvider.overrideWith((ref) async => null),
            tileCacheProvider.overrideWithValue(const DisabledMapCachingProvider()),
            portalKeyStoreProvider.overrideWithValue(keys),
            rainProgramProvider.overrideWithValue(rainProgram),
            slowLoadingProvider.overrideWith(() => SlowLoading(settings)),
          ],
          retry: noRetry,
          child: MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  // What the card of the key shows, at the top of the screen.
                  Consumer(
                    builder: (context, ref, _) => Text(switch (ref.watch(portalKeyRefusedProvider)) {
                      AsyncData(value: true) => 'refused',
                      _ => 'accepted',
                    }),
                  ),
                  // A map fills the height that it gets.
                  SizedBox(
                    height: 280,
                    child: RainMap(place: bordeaux, view: .plus24),
                  ),
                ],
              ),
            ),
            localizationsDelegates: meteokTextsDelegates,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('refused'), findsOneWidget);
      await keys.save('a-new-key');
      await tester.pumpAndSettle();
      // The new tries of the client.
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('accepted'), findsOneWidget);
    },
  );

  testWidgets(
    'the page of the keys: what each one gives, and where to get '
    'it',
    (tester) async {
      final keys = ApiKeyStore.portal(MemorySecretStorage());
      final rainbowKeys = ApiKeyStore.rainbow(MemorySecretStorage());
      await tester.pumpWidget(
        app(
          keys: keys,
          rainbowKeys: rainbowKeys,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(
        find.text('Rainbow: not set · Météo-France: not set'),
        findsOneWidget,
      );
      await tester.tap(find.text('API keys'));
      await tester.pumpAndSettle();
      // Nothing blinks: no card opened the page.
      expect(
        find.byType(BlinkingTarget),
        findsNothing,
      );
      for (final text in [
        'Rain of the next hour',
        'Temperature now',
        'Start the free plan',
        'subscribe to AROME and AROME-PI',
      ]) {
        expect(
          find.textContaining(text),
          findsOneWidget,
        );
      }
      expect(find.text('Remove'), findsNothing);

      await keys.save('a-key');
      await tester.pumpAndSettle();
      expect(find.text('Remove'), findsOneWidget);
      expect(
        find.textContaining('subscribe to AROME'),
        findsNothing,
      );
      expect(
        find.textContaining('Start the free plan'),
        findsOneWidget,
      );
      await rainbowKeys.save('a-key');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('website of'),
        findsNothing,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.text('Rainbow: set · Météo-France: set'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the key field keeps only what a header accepts',
    (tester) async {
      final keys = ApiKeyStore.portal(MemorySecretStorage());
      await tester.pumpWidget(app(keys: keys));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('API keys'));
      await tester.pumpAndSettle();
      await tester.enterText(keyField(.portal), 'a-\u200bkey\u00e9 ');
      await tapSave(tester, .portal);
      expect(keys.key?.value, 'a-key');
    },
  );

  testWidgets(
    'seven lines, full to the step on the screen',
    (tester) async {
      await tester.pumpWidget(app(animations: true));
      await pumpMap(tester);
      final colors = ColorScheme.of(tester.element(find.byType(MapProgress)));
      for (final shown in [0, 1, 2, 3, 4, 5, 6, 0]) {
        expect(mapTime(loopStep(shown)), findsOneWidget);
        final lines = [
          for (final line in tester.widgetList<DecoratedBox>(
            find.descendant(
              matching: find.byType(DecoratedBox),
              of: find.byType(MapProgress),
            ),
          ))
            (line.decoration as BoxDecoration).color,
        ];
        expect(lines, hasLength(7));
        final now = lines.removeAt(3);
        final full = [for (final line in lines) line == colors.inversePrimary];
        final before = shown < 3 ? shown + 1 : shown;
        expect(
          full,
          [for (var i = 0; i < 6; i++) i < before || shown == 6],
        );
        // The line of now has its own color, full or not.
        expect(now == MapProgress.nowColor, shown >= 3);
        expect(lines, isNot(contains(now)));
        await tester.pump(MapFrames.stepTime);
      }
    },
  );

  testWidgets(
    'the empty lines show on the light map, in the two themes',
    (
      tester,
    ) async {
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: const MapProgress(count: 7, now: 3, shown: 0),
            localizationsDelegates: meteokTextsDelegates,
            theme: appTheme(
              brightness: brightness,
              seed: AppLogo.color,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final [full, ..., empty] = [
          for (final line in tester.widgetList<DecoratedBox>(
            find.descendant(
              matching: find.byType(DecoratedBox),
              of: find.byType(MapProgress),
            ),
          ))
            Color.alphaBlend(
              (line.decoration as BoxDecoration).color ?? fail('No color'),
              const Color(0xFFFFFFFF),
            ).computeLuminance(),
        ];
        expect(empty, lessThan(0.15));
        expect(full, greaterThan(0.4));
      }
    },
  );

  testWidgets(
    'the images come one after the other: always seven lines',
    (
      tester,
    ) async {
      Widget frames(Set<int> loaded) {
        return MaterialApp(
          home: MapFrames(
            frames: [
              for (var i = 0; i < 7; i++)
                MapFrame(
                  layer: const SizedBox(),
                  state: loaded.contains(i) ? .ready : .loads,
                  time: loopStep(i),
                ),
            ],
            now: 3,
            view: RainView.now,
          ),
          localizationsDelegates: meteokTextsDelegates,
        );
      }

      void expectShown(int shown) {
        final lines = tester.widget<MapProgress>(find.byType(MapProgress));
        expect(lines.count, 7);
        expect(lines.shown, shown);
      }

      await tester.pumpWidget(frames({3}));
      expectShown(3);
      await tester.pump(MapFrames.stepTime);
      expectShown(3);
      await tester.pumpWidget(frames({0, 3}));
      expectShown(0);
      await tester.pump(MapFrames.stepTime);
      expectShown(3);
      await tester.pump(MapFrames.stepTime);
      expectShown(0);
    },
  );

  testWidgets(
    'the time: its icon, at the same place on the three maps',
    (
      tester,
    ) async {
      await tester.pumpWidget(app(hours: dryDays, portalKey: 'a-key'));
      final places = <Offset>{};
      for (final (view, icon) in [
        ('Now', Icons.schedule),
        ('+24 h', Icons.today),
        ('+48 h', Icons.event),
      ]) {
        await tester.tap(find.text(view));
        await pumpMap(tester);
        final time = find.descendant(
          matching: find.byIcon(icon),
          of: find.byType(MapFrames),
        );
        // The same icon is on the button of the view.
        expect(find.byIcon(icon), findsAtLeast(2));
        places.add(tester.getTopLeft(time) - tester.getTopLeft(find.byType(FlutterMap)));
      }
      expect(places, hasLength(1));
    },
  );

  for (final (view, zoom, hours) in [('+24 h', 6, 12), ('+48 h', 5, 36)]) {
    testWidgets(
      '$view: the rain of AROME, $hours hours after now',
      (
        tester,
      ) async {
        final asked = <Uri>[];
        await tester.pumpWidget(
          app(
            hours: dryDays,
            map: (request) {
              asked.add(request.url);
              return blankRain(request);
            },
            portalKey: 'a-key',
          ),
        );
        await pumpMap(tester);
        expect(asked, isEmpty);
        await tester.tap(find.text(view));
        await pumpMap(tester);
        expect(
          asked.map((ask) => ask.path).toSet(),
          {
            '/public/arome/1.0/wms/MF-NWP-HIGHRES-AROME-001-FRANCE-WMS/GetMap',
          },
        );
        final images = asked.where((ask) => ask.queryParameters['width'] != '1');
        expect(images, hasLength(1));
        // AROME has an image for each full hour: 14:00, and not 14:32.
        final time = DateTime.utc(2026, 12, 10, 14 + hours);
        expect(
          {
            for (final ask in images) DateTime.parse(ask.queryParameters['time'] ?? ''),
          },
          {time},
        );
        expect(
          find.descendant(
            matching: find.text(lookupMeteokTexts(const Locale('en')).dayClock(time)),
            of: find.byType(MapFrames),
          ),
          findsOneWidget,
        );
        expect(find.byType(MapProgress), findsNothing);
        final map = tester.element(find.byType(BaseMapLayer).first);
        expect(MapCamera.of(map).zoom, zoom);
      },
    );
  }

  testWidgets(
    'out of the zone of AROME: a map with no rain, no problem',
    (
      tester,
    ) async {
      var place = placeAt(latitude: 40.71, longitude: -74.01);
      var asked = 0;
      await tester.pumpWidget(
        app(
          hours: dryDays,
          map: (request) {
            // Not the small image that checks the key.
            if (request.url.queryParameters['bbox'] != '46.0,2.0,46.01,2.01') {
              asked++;
            }
            return blankRain(request);
          },
          place: () async => place,
          portalKey: 'a-key',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('+24 h'));
      await pumpMap(tester);
      await tester.pumpAndSettle();
      const failed = 'The rain on the map is not available now.';
      expect(asked, 0);
      expect(mapLoader, findsNothing);
      expect(rainTime, findsOneWidget);
      expect(find.text(failed), findsNothing);

      place = placeAt(latitude: 48.86, longitude: 2.35);
      await tester.pump(refreshPeriod);
      await pumpMap(tester);
      await tester.pumpAndSettle();
      expect(asked, 1);
      expect(mapLoader, findsNothing);
      expect(rainTime, findsOneWidget);
    },
  );

  testWidgets(
    'another view and back: the same map, with no new tile',
    (
      tester,
    ) async {
      var tiles = 0;
      await tester.pumpWidget(
        app(
          hours: dryDays,
          portalKey: 'a-key',
          tiles: (request) {
            tiles++;
            return blankRain(request);
          },
        ),
      );
      await pumpMap(tester);
      final map = tester.state(find.byType(FlutterMap));
      final loaded = tiles;
      expect(loaded, greaterThan(0));
      await tester.tap(find.text('+24 h'));
      await pumpMap(tester);
      expect(
        tester.state(find.byType(FlutterMap)),
        isNot(map),
      );
      await tester.tap(find.text('Now'));
      // At the first frame: the rain is there with the base.
      await tester.pump();
      expect(
        tester.state(find.byType(FlutterMap)),
        map,
      );
      expect(rainTime, findsOneWidget);
      expect(tiles, loaded);
    },
  );

  testWidgets(
    'new data under another view: its map has them at its return',
    (
      tester,
    ) async {
      final tiles = <String>[];
      var images = 0;
      var time = firstStep;
      await tester.pumpWidget(
        app(
          clock: () => time.add(const Duration(minutes: 2)),
          hours: dryDays,
          map: (request) {
            if (request.url.queryParameters['width'] != '1') images++;
            return blankRain(request);
          },
          portalKey: 'a-key',
          snapshot: () => http.Response(jsonEncode(snapshotJson(time)), 200),
          tiles: (request) {
            tiles.add(request.url.path);
            return blankRain(request);
          },
        ),
      );
      await pumpMap(tester);
      await tester.tap(find.text('+24 h'));
      await pumpMap(tester);
      expect(images, 1);

      time = firstStep.add(const Duration(hours: 1));
      await tester.pump(refreshPeriod);
      await pumpMap(tester);
      expect(tester.takeException(), isNull);
      tiles.clear();
      await tester.tap(find.text('Now'));
      await pumpMap(tester);
      expect(tester.takeException(), isNull);
      expect(mapTime(time), findsOneWidget);
      // They are already there: the base does not come before the rain.
      expect(tiles, isEmpty);

      await tester.pump(refreshPeriod);
      await pumpMap(tester);
      images = 0;
      await tester.tap(find.text('+24 h'));
      await pumpMap(tester);
      expect(tester.takeException(), isNull);
      expect(rainTime, findsOneWidget);
      expect(images, 0);
    },
  );

  testWidgets(
    'a tile that failed is asked again at the next reading',
    (
      tester,
    ) async {
      var works = false;
      await tester.pumpWidget(
        app(
          tiles: (request) => works ? blankRain(request) : http.Response('', 404),
        ),
      );
      await pumpMap(tester);
      expect(
        find.textContaining('not available now'),
        findsOneWidget,
      );
      works = true;
      await tester.pump(refreshPeriod);
      await pumpMap(tester);
      expect(
        find.textContaining('not available now'),
        findsNothing,
      );
      expect(rainTime, findsOneWidget);
    },
  );

  testWidgets(
    'a key that the portal refuses: the map of now works',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          hours: dryDays,
          map: (_) => http.Response('', 403),
          portalKey: 'a-key',
        ),
      );
      await pumpMap(tester);
      expect(
        find.textContaining('refused the API key'),
        findsNothing,
      );
      expect(rainTime, findsOneWidget);
    },
  );

  testWidgets(
    'the rain covers the map, and has its place on it',
    (
      tester,
    ) async {
      // A phone: the zone of AROME is not as wide as the default screen.
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 1200);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(hours: dryDays, portalKey: 'a-key'));
      await pumpMap(tester);
      double covered(Finder images) {
        final map = tester.getRect(find.byType(FlutterMap));
        final zones = tester.widgetList(images).map((image) => tester.getRect(find.byWidget(image)).intersect(map));
        return zones.fold(
              0.0,
              (sum, zone) => sum + zone.width * zone.height,
            ) /
            (map.width * map.height);
      }

      Finder rain(Finder images) {
        return find.descendant(
          matching: images,
          of: find.byType(MapFrames),
        );
      }

      final tiles = find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is RainPainter);
      expect(
        covered(rain(tiles)),
        moreOrLessEquals(1, epsilon: 1e-3),
      );

      await tester.tap(find.text('+48 h'));
      await pumpMap(tester);
      final image = rain(find.byType(MercatorOverlayImage));
      final zone = tester.widget<MercatorOverlayImage>(image).bounds;
      final map = MapCamera.of(tester.element(image));
      // A tall map goes out of the zone of AROME: the rain covers the rest.
      expect(zone, aromeZone(map.visibleBounds));
    },
  );

  group(
    'saved places',
    () {
      final home = SavedPlace(
        name: PlaceName('Home'),
        place: placeAt(latitude: 44.86, longitude: -0.58),
        town: TownName('Bordeaux'),
      );

      /// A store with [places] in it.
      Future<SavedPlacesStore> saved(List<SavedPlace> places) async {
        final store = SavedPlacesStore(settings);
        for (final place in places) {
          await store.add(place);
        }
        return store;
      }

      /// The place of the rain map of now.
      MapCamera camera(WidgetTester tester) {
        return MapCamera.of(tester.element(find.byType(MapFrames)));
      }

      testWidgets(
        'the name of the place opens the menu of the places',
        (
          tester,
        ) async {
          var asked = 0;
          final store = await tester.runAsync(() => saved([home]));
          await tester.pumpWidget(
            app(
              place: () async {
                asked++;
                return placeAt(latitude: 48.86, longitude: 2.35);
              },
              places: store,
            ),
          );
          await pumpMap(tester);
          expect(
            find.byTooltip('Change the place'),
            findsOneWidget,
          );
          await tester.tap(find.text('Paris'));
          await tester.pumpAndSettle();
          expect(find.text('Here'), findsOneWidget);
          expect(
            find.text('Where the phone is'),
            findsOneWidget,
          );
          expect(find.text('Bordeaux'), findsOneWidget);
          expect(find.text('Add a place'), findsOneWidget);

          final before = asked;
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          await pumpMap(tester);
          expect(find.text('Home'), findsOneWidget);
          expect(find.text('Paris'), findsNothing);
          expect(
            camera(tester).center.latitude,
            closeTo(44.86, 1e-6),
          );
          // A saved place needs no location.
          expect(asked, before);

          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          expect(find.byIcon(Icons.check), findsOneWidget);
          await tester.tap(find.text('Here'));
          await tester.pumpAndSettle();
          await pumpMap(tester);
          expect(find.text('Paris'), findsOneWidget);
          expect(
            camera(tester).center.latitude,
            closeTo(48.86, 1e-6),
          );
        },
      );

      testWidgets(
        'a new place: found by its name, saved, then shown',
        (
          tester,
        ) async {
          final store = SavedPlacesStore(settings);
          await tester.pumpWidget(
            app(
              places: store,
              towns: () => http.Response(
                '[{"nom":"Bordeaux","centre":{"type":"Point",'
                '"coordinates":[-0.5848,44.8624]},"codeDepartement":"33"}]',
                200,
              ),
            ),
          );
          await pumpMap(tester);
          await tester.tap(find.text('Paris'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Add a place'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'Bord');
          await tester.pump(PlaceSearchScreen.pause);
          await tester.pumpAndSettle();
          expect(
            find.text('Department 33'),
            findsOneWidget,
          );
          await tester.tap(find.text('Bordeaux'));
          await tester.pumpAndSettle();
          await pumpMap(tester);
          expect(
            find.byType(PlaceSearchScreen),
            findsNothing,
          );
          expect(find.text('Bordeaux'), findsOneWidget);
          expect(
            store.places.single.place,
            placeAt(latitude: 44.8624, longitude: -0.5848),
          );
          expect(
            camera(tester).center.latitude,
            closeTo(44.8624, 0.01),
          );
        },
      );

      testWidgets(
        'the search tells a name with no town, and a failure',
        (
          tester,
        ) async {
          var fails = true;
          await tester.pumpWidget(
            app(
              towns: () => fails ? http.Response('', 500) : http.Response('[]', 200),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Paris'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Add a place'));
          await tester.pumpAndSettle();
          // One letter: no request.
          await tester.enterText(find.byType(TextField), 'B');
          await tester.pump(PlaceSearchScreen.pause);
          expect(
            find.byType(LinearProgressIndicator),
            findsNothing,
          );

          await tester.enterText(find.byType(TextField), 'Bzz');
          await tester.pump(PlaceSearchScreen.pause);
          await tester.pumpAndSettle();
          expect(
            find.textContaining("Can't search the towns"),
            findsOneWidget,
          );
          fails = false;
          await tester.tap(find.text('Try again'));
          await tester.pumpAndSettle();
          expect(
            find.text('No town in France with this name.'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'slow loading: the bar of the search stays 4 seconds',
        (
          tester,
        ) async {
          await tester.pumpWidget(
            app(
              slow: true,
              towns: () => http.Response('[]', 200),
            ),
          );
          await tester.pump(SlowLoading.shortest);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Paris'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Add a place'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'Bzz');
          await tester.pump(PlaceSearchScreen.pause);
          await tester.pump();
          expect(
            find.text('No town in France with this name.'),
            findsOneWidget,
          );
          expect(
            find.byType(LinearProgressIndicator),
            findsOneWidget,
          );
          await tester.pump(SlowLoading.shortest);
          await tester.pumpAndSettle();
          expect(
            find.byType(LinearProgressIndicator),
            findsNothing,
          );
        },
      );

      testWidgets(
        'no forecast for a new place: not the one of the old place',
        (
          tester,
        ) async {
          final store = await tester.runAsync(() => saved([home]));
          var fails = false;
          await tester.pumpWidget(
            app(
              hours: () => fails ? http.Response('', 500) : dryDays(),
              minutes: () => fails ? http.Response('', 500) : http.Response(jsonEncode(minutesJson([0, 0, 5])), 200),
              places: store,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('+24 h'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Now'));
          await tester.pumpAndSettle();
          expect(
            find.text('Rain in 8 min'),
            findsOneWidget,
          );

          fails = true;
          await tester.tap(find.text('Paris'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          for (final view in ['Now', '+24 h']) {
            await tester.tap(find.text(view));
            await tester.pumpAndSettle();
            expect(
              find.textContaining("Can't get the forecast"),
              findsOneWidget,
            );
            expect(
              find.byType(ViewTop),
              findsNothing,
              reason: view,
            );
            expect(
              find.byType(ViewSkeleton),
              findsNothing,
              reason: view,
            );
          }

          // The line of the place stays: the user can go back.
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          fails = false;
          await tester.tap(find.text('Here'));
          await tester.pumpAndSettle();
          expect(find.text('Paris'), findsOneWidget);
          expect(find.byType(ViewTop), findsOneWidget);
        },
      );

      testWidgets(
        'a new place: the map of +24 h waits for its rain',
        (
          tester,
        ) async {
          final store = await tester.runAsync(() => saved([home]));
          var answer = Completer<void>()..complete();
          await tester.pumpWidget(
            app(
              hours: dryDays,
              map: (request) async {
                await answer.future;
                return blankRain(request);
              },
              places: store,
              portalKey: 'a-key',
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('+24 h'));
          await pumpMap(tester);
          await tester.pumpAndSettle();
          expect(mapLoader, findsNothing);
          expect(rainTime, findsOneWidget);

          answer = Completer<void>();
          await tester.tap(find.text('Paris'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          await pumpMap(tester);
          await tester.pumpAndSettle();
          // The forecast is there, not the image.
          expect(find.byType(ViewSkeleton), findsNothing);
          expect(mapLoader, findsOneWidget);
          expect(rainTime, findsNothing);

          answer.complete();
          await pumpMap(tester);
          await tester.pumpAndSettle();
          expect(mapLoader, findsNothing);
          expect(rainTime, findsOneWidget);
        },
      );

      testWidgets(
        'a new place on +24 h: its forecast is read one time',
        (
          tester,
        ) async {
          final store = await tester.runAsync(() => saved([home]));
          var readings = 0;
          await tester.pumpWidget(
            app(
              hours: () {
                readings++;
                return dryDays();
              },
              places: store,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('+24 h'));
          await tester.pumpAndSettle();
          expect(readings, 1);
          await tester.tap(find.text('Paris'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          expect(find.byType(ViewTop), findsOneWidget);
          expect(readings, 2);
        },
      );

      testWidgets(
        'back to Here with no location: no sign of the saved place',
        (
          tester,
        ) async {
          final store = await tester.runAsync(() => saved([home]));
          await tester.pumpWidget(
            app(
              names: () => http.Response('[{"nom":"Bordeaux"}]', 200),
              place: () => Future.error(const LocationOff()),
              places: store,
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Choose a place'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          expect(find.byType(ViewTop), findsOneWidget);
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Here'));
          await tester.pumpAndSettle();
          expect(
            find.text('Choose a place'),
            findsOneWidget,
          );
          expect(find.text('Bordeaux'), findsNothing);
          expect(find.byType(RainMap), findsNothing);
        },
      );

      testWidgets(
        'no location: a saved place shows its weather',
        (tester) async {
          // Each problem of the location: refused, off, or no position in time.
          for (final problem in const <LocationFailure>[
            LocationRefused(forever: true),
            LocationOff(),
            NoPosition(),
          ]) {
            final store = await tester.runAsync(() => saved([home]));
            await tester.pumpWidget(const SizedBox());
            await tester.pumpWidget(
              app(
                place: () => Future.error(problem),
                places: store,
              ),
            );
            await tester.pumpAndSettle();
            expect(
              find.text('Rain in 8 min'),
              findsNothing,
              reason: '$problem',
            );
            await tester.tap(find.text('Choose a place'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Home'));
            await tester.pumpAndSettle();
            expect(
              find.byType(SetupCard),
              findsNothing,
              reason: '$problem',
            );
            expect(
              find.text('Rain in 8 min'),
              findsOneWidget,
              reason: '$problem',
            );
            expect(
              find.text('Home'),
              findsOneWidget,
              reason: '$problem',
            );
          }
        },
      );

      testWidgets(
        'the chosen place removed: back to Here',
        (tester) async {
          final store = await tester.inRealTime(() => saved([home]));
          await tester.pumpWidget(app(places: store));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Paris'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          expect(find.text('Home'), findsOneWidget);

          await tester.tap(find.byTooltip('Settings'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Saved places'));
          await tester.pumpAndSettle();
          await tester.drag(find.text('Home'), const Offset(-700, 0));
          await tester.pumpAndSettle();
          await tester.pageBack();
          await tester.pumpAndSettle();
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.text('Paris'), findsOneWidget);
          expect(find.text('Home'), findsNothing);
        },
      );

      testWidgets(
        'the settings rename and remove the places, and add none',
        (
          tester,
        ) async {
          final store = await tester.inRealTime(() => saved([home]));
          await tester.pumpWidget(app(places: store));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Settings'));
          await tester.pumpAndSettle();
          expect(find.text('1 place'), findsOneWidget);
          await tester.tap(find.text('Saved places'));
          await tester.pumpAndSettle();
          expect(find.text('Home'), findsOneWidget);
          expect(find.text('Bordeaux'), findsOneWidget);

          // Only the button renames: a tap on the row does nothing.
          await tester.tap(find.text('Home'));
          await tester.pumpAndSettle();
          expect(find.byType(TextField), findsNothing);
          await tester.tap(find.byTooltip('Rename the place'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'Work');
          await tester.tap(find.text('Save'));
          await tester.pumpAndSettle();
          expect(store.places.single.name, 'Work');
          expect(find.text('Work'), findsOneWidget);

          await tester.drag(find.text('Work'), const Offset(-700, 0));
          await tester.pumpAndSettle();
          expect(store.places, isEmpty);
          expect(
            find.textContaining('No saved place yet'),
            findsOneWidget,
          );
          expect(find.text('Add a place'), findsNothing);
        },
      );

      testWidgets(
        'a long press in the settings moves a place',
        (tester) async {
          final work = SavedPlace(
            name: PlaceName('Work'),
            place: placeAt(latitude: 45.76, longitude: 4.84),
            town: TownName('Lyon'),
          );
          final store = await tester.inRealTime(() => saved([home, work]));
          await tester.pumpWidget(app(places: store));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Settings'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Saved places'));
          await tester.pumpAndSettle();

          final gesture = await tester.startGesture(tester.getCenter(find.text('Home')));
          await tester.pump(const Duration(milliseconds: 600));
          for (var step = 0; step < 4; step++) {
            await gesture.moveBy(const Offset(0, 30));
            await tester.pump(const Duration(milliseconds: 100));
          }
          await gesture.up();
          await tester.pumpAndSettle();
          expect(store.places, [work, home]);
        },
      );
    },
  );
}

/// Saves the text of the field of [source].
Future<void> tapSave(
  WidgetTester tester,
  KeySource source,
) async {
  // Save turns on with the text.
  await tester.pump();
  // Rainbow is the first one.
  final save = source == .rainbow ? find.text('Save').first : find.text('Save').last;
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
  await tester.pumpAndSettle();
}
