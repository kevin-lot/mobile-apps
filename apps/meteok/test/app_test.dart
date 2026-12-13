import 'dart:async';
import 'dart:convert';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart'
    show
        AppBar,
        AppLifecycleState,
        BoxDecoration,
        Builder,
        Color,
        ColorScheme,
        Brightness,
        ColorFiltered,
        DecoratedBox,
        Icons,
        Image,
        Material,
        MaterialApp,
        MediaQuery,
        NavigationBar,
        Offset,
        Scaffold,
        ScrollableState,
        Scrollable,
        Size,
        SizedBox,
        TextButton,
        TextField,
        Tooltip,
        Widget;
import 'package:meteok/main.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/portal_key.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/sun.dart';
import 'package:meteok/src/ui/app_logo.dart';
import 'package:meteok/src/ui/day_view.dart';
import 'package:meteok/src/ui/headline_icon.dart';
import 'package:meteok/src/ui/rain_map.dart';
import 'package:meteok/src/ui/rain_screen.dart';
import 'package:meteok/src/ui/rain_view.dart';
import 'package:meteok/src/ui/rain_words.dart';
import 'package:meteok/src/ui/settings_screen.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/spinning_refresh.dart';

import 'blank_tiles.dart';
import 'forecasts.dart';

void main() {
  final now = firstStep.add(const Duration(minutes: 2));

  /// The step [index] of the loop of the map of now: the step of now is 3.
  DateTime loopStep(int index) =>
      firstStep.add(Duration(minutes: 15 * (index - 3)));

  /// The time of the step that the map shows.
  Finder mapTime(DateTime step) => find.descendant(
    of: find.byType(RainFrames),
    matching: find.text(clock(step)),
  );

  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  /// Reads the forecast, then the images of the map. No time passes: the map
  /// shows its first step.
  Future<void> pumpMap(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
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
  http.Response dryDays() => http.Response(
    jsonEncode(
      hoursJson(List.filled(48, 0), start: RainPeriod.plus24.start(now)),
    ),
    200,
  );

  /// The logo in its disc, at the top of the screen: a reading runs.
  final loader = find.descendant(
    of: find.byType(SpinningRefresh),
    matching: find.byType(AppLogo),
  );

  /// With [keys], the key of the portal comes from them, as in the app. With
  /// [animations], the icon of the headline never settles: use [pumpMoving].
  Widget app({
    bool animations = false,
    int available = 1,
    http.Response Function()? hours,
    PortalKeyStore? keys,
    List<int> levels = const [1, 1, 3, 3, 2, 1, 1, 1, 1],
    http.Response Function(http.Request) map = blankRain,
    Future<Place> Function()? place,
    String portalKey = '',
    String token = 'a-token',
  }) => ProviderScope(
    overrides: [
      clockProvider.overrideWithValue(() => now),
      httpClientProvider.overrideWithValue(
        MockClient(
          (request) async => switch (request.url.path) {
            '/v2/forecast' => hours!(),
            '/v3/rain' => http.Response(
              jsonEncode(rainJson(levels, available: available)),
              200,
            ),
            _ => map(request),
          },
        ),
      ),
      mapTilesProvider.overrideWithValue(BlankTiles()),
      portalKeyStoreProvider.overrideWithValue(keys ?? PortalKeyStore()),
      meteoFranceTokenProvider.overrideWithValue(token),
      if (keys == null)
        portalKeyProvider.overrideWithValue(PortalKey.of(portalKey)),
      placeProvider.overrideWith(
        (ref) =>
            place?.call() ?? Future.value((latitude: 48.86, longitude: 2.35)),
      ),
    ],
    retry: noRetry,
    child: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: !animations),
        child: const MeteokApp(),
      ),
    ),
  );

  testWidgets('the rain of the next hour: a sentence and a graph', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('Rain in 8 min'), findsOneWidget);
    expect(find.text('Paris 4e'), findsOneWidget);
    final timeline = tester.widget<RainTimeline>(find.byType(RainTimeline));
    expect(timeline.steps, hasLength(9));
    expect(find.text(flaggedNote), findsNothing);
  });

  testWidgets('no rain: the sun or the moon, from the place and the time', (
    tester,
  ) async {
    final signs = <HeadlineSign>{};
    // Paris, then the other side of the world.
    for (final place in [
      (latitude: 48.86, longitude: 2.35),
      (latitude: -48.86, longitude: -177.65),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          hours: dryDays,
          levels: List.filled(9, 1),
          place: () async => place,
        ),
      );
      final expected = sunIsUp(place, now)
          ? HeadlineSign.dryDay
          : HeadlineSign.dryNight;
      for (final view in ['Now', '+24 h', '+48 h']) {
        await tester.tap(find.text(view));
        await tester.pumpAndSettle();
        final icon = tester.widget<HeadlineIcon>(find.byType(HeadlineIcon));
        expect(icon.sign, expected, reason: view);
        signs.add(icon.sign);
      }
    }
    expect(signs, {HeadlineSign.dryDay, HeadlineSign.dryNight});
  });

  testWidgets('the design of the two apps: the theme, the bars, the tooltips', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final root = tester.widget<MaterialApp>(find.byType(MaterialApp));
    for (final (theme, brightness) in [
      (root.theme!, Brightness.light),
      (root.darkTheme!, Brightness.dark),
    ]) {
      expect(theme, appTheme(brightness: brightness, seed: AppLogo.color));
    }
    expect(tester.getSize(find.byType(NavigationBar)).height, bottomBarHeight);

    final view = find
        .ancestor(matching: find.byType(Tooltip), of: find.text('+24 h'))
        .last;
    final center = tester.getCenter(view);
    await tester.longPress(view);
    await tester.pumpAndSettle();
    // The label, then the tooltip above it.
    final words = find.text('+24 h');
    expect(words, findsNWidgets(2));
    final above = center.dy - tooltips.verticalOffset!;
    expect(
      tester.getBottomLeft(words.last).dy,
      inInclusiveRange(above - 8, above),
    );
  });

  testWidgets('the bar at the bottom: now, +24 h and +48 h', (tester) async {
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
    expect(find.text('No rain for 23 h'), findsOneWidget);
    expect(find.text('12° / 12°'), findsOneWidget);
    expect(find.byType(RainTimeline), findsNothing);
    RainView shown() => tester.widget<RainMap>(find.byType(RainMap)).view;
    expect(shown(), RainView.plus24);

    await tester.tap(find.text('+48 h'));
    await tester.pumpAndSettle();
    // From 14:32 to the hour that starts 32 hours after 14:00.
    expect(find.text('Rain in 31 h'), findsOneWidget);
    expect(find.text('3° / 12°'), findsOneWidget);
    expect(shown(), RainView.plus48);

    await tester.tap(find.text('Now'));
    await tester.pumpAndSettle();
    expect(find.text('Rain in 8 min'), findsOneWidget);
    expect(shown(), RainView.now);
  });

  testWidgets('the map is at the same place in each view', (tester) async {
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
      // Rain and no rain, with a note of Météo-France and without it.
      for (final (levels, available, hours) in [
        (const [1, 1, 3, 3, 2, 1, 1, 1, 1], 1, 0),
        (List.filled(9, 1), 0, 2),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          app(
            available: available,
            hours: () => http.Response(
              jsonEncode(
                hoursJson(
                  List.filled(60, hours),
                  start: now.subtract(const Duration(hours: 1)),
                ),
              ),
              200,
            ),
            levels: levels,
          ),
        );
        await tester.pumpAndSettle();
        for (final view in ['Now', '+24 h', '+48 h']) {
          await tester.tap(find.text(view));
          await tester.pumpAndSettle();
          tops.add(tester.getTopLeft(find.byType(RainMap)).dy);
        }
      }
      expect(tops, hasLength(1), reason: '$width, text × $textScale');
    }
  });

  testWidgets('a day that fails: its problem, and the next hour stays', (
    tester,
  ) async {
    var fails = true;
    await tester.pumpWidget(
      app(hours: () => fails ? http.Response('', 500) : dryDays()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('+48 h'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Can't get the forecast"), findsOneWidget);
    fails = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No rain'), findsOneWidget);
    await tester.tap(find.text('Now'));
    await tester.pumpAndSettle();
    expect(find.text('Rain in 8 min'), findsOneWidget);
  });

  testWidgets('a place flagged by Météo-France: the forecast and a note', (
    tester,
  ) async {
    await tester.pumpWidget(app(available: 0));
    await tester.pumpAndSettle();
    expect(find.text('Rain in 8 min'), findsOneWidget);
    await tester.scrollUntilVisible(find.text(flaggedNote), 100);
    expect(
      tester.getTopLeft(find.text(flaggedNote)).dy,
      greaterThan(tester.getBottomLeft(find.byType(RainMap)).dy),
    );
  });

  testWidgets('the graph has a text for a screen reader', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('^From .*moderate rain until')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('a new reading fails: the problem above the old forecast', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      app(
        place: () async {
          calls++;
          if (calls > 1) throw const LocationOff();
          return (latitude: 48.86, longitude: 2.35);
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(refreshPeriod);
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.textContaining('location of the phone is off'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Rain in 8 min'), findsOneWidget);
  });

  testWidgets('the reading of each 5 minutes: the loader, over the forecast', (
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
              ? Future.value((latitude: 48.86, longitude: 2.35))
              : second.future;
        },
      ),
    );
    await pumpMoving(tester);
    expect(loader, findsNothing);
    await tester.pump(refreshPeriod);
    await tester.pump(const Duration(milliseconds: 100));
    expect(loader, findsOneWidget);
    expect(find.text('Rain in 8 min'), findsOneWidget);
    second.complete((latitude: 48.86, longitude: 2.35));
    await pumpMoving(tester);
    expect(loader, findsNothing);
  });

  testWidgets('try again after a problem: the wait shows', (tester) async {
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
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(loader, findsOneWidget);
    expect(find.bySemanticsLabel('Updating'), findsOneWidget);
    second.complete((latitude: 48.86, longitude: 2.35));
    await pumpMoving(tester);
    expect(find.text('Rain in 8 min'), findsOneWidget);
    expect(loader, findsNothing);
  });

  testWidgets('the first wait: the logo comes down in a disc', (tester) async {
    final place = Completer<Place>();
    await tester.pumpWidget(app(animations: true, place: () => place.future));
    await tester.pump(const Duration(milliseconds: 100));
    final top = tester.getTopLeft(loader).dy;
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getTopLeft(loader).dy, greaterThan(top));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getSize(loader), const Size.square(SpinningRefresh.size));
    final logo = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(AppLogo),
    );
    expect(logo, findsOneWidget);
    expect(tester.getCenter(logo).dx, lessThan(56));
    expect(find.bySemanticsLabel('Meteok'), findsWidgets);
    place.complete((latitude: 48.86, longitude: 2.35));
    await pumpMoving(tester);
    expect(find.text('Rain in 8 min'), findsOneWidget);
    expect(loader, findsNothing);
  });

  testWidgets('a pull: the same logo in a disc, until the reading ends', (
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
              ? Future.value((latitude: 48.86, longitude: 2.35))
              : second.future;
        },
      ),
    );
    await pumpMoving(tester);
    await tester.fling(find.text('Rain in 8 min'), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(loader, findsOneWidget);
    expect(tester.getSize(loader), const Size.square(SpinningRefresh.size));
    final disc = tester.widget<Material>(
      find.ancestor(of: loader, matching: find.byType(Material)).first,
    );
    expect(disc.color, AppLogo.color);
    expect(calls, 2);
    second.complete((latitude: 48.86, longitude: 2.35));
    await pumpMoving(tester);
    expect(find.text('Rain in 8 min'), findsOneWidget);
    expect(loader, findsNothing);
  });

  testWidgets('a dialog of Android does not read the place again', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      app(
        place: () async {
          calls++;
          return (latitude: 48.86, longitude: 2.35);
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
  });

  testWidgets('in the background, the timers do not read the place', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      app(
        place: () async {
          calls++;
          return (latitude: 48.86, longitude: 2.35);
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
  });

  testWidgets('no rain at all: the dry sentence', (tester) async {
    await tester.pumpWidget(app(levels: List.filled(9, 1)));
    await tester.pumpAndSettle();
    expect(find.text('No rain for 58 min'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        // One node: the headline, then its time.
        RegExp('No rain for 58 min\nuntil ${clock(stepStart(9))}'),
      ),
      findsOneWidget,
    );
    expect(find.text(clock(stepStart(9))), findsWidgets);
  });

  testWidgets('the permission refused for ever: the settings of the app', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(place: () => Future.error(const LocationRefused(forever: true))),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('needs your location'), findsOneWidget);
    expect(find.text('Open settings'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('try again asks for the place again', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      app(
        place: () async {
          calls++;
          if (calls == 1) throw const LocationOff();
          return (latitude: 48.86, longitude: 2.35);
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('location of the phone is off'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('Rain in 8 min'), findsOneWidget);
  });

  testWidgets('the API key: entered in the settings, the rain on the map', (
    tester,
  ) async {
    final keys = PortalKeyStore();
    await tester.pumpWidget(app(keys: keys));
    await tester.pumpAndSettle();
    expect(find.byType(RainFrames), findsNothing);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Not set: no rain maps'), findsOneWidget);
    await tester.tap(find.text(keyTitle));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' a-key ');
    // Save turns on with the text.
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(keys.key?.value, 'a-key');
    expect(find.text('Set: the rain maps'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(RainFrames), findsOneWidget);
  });

  testWidgets('Remove: no more key, and no more rain on the map', (
    tester,
  ) async {
    final keys = PortalKeyStore();
    await keys.save('a-key');
    await tester.pumpWidget(app(keys: keys));
    await tester.pumpAndSettle();
    expect(find.byType(RainFrames), findsOneWidget);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(keyTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(keys.key, isNull);
    expect(find.text('Not set: no rain maps'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(RainFrames), findsNothing);
  });

  testWidgets('the map: under the graph, on the place, fixed', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final map = tester.widget<RainMap>(find.byType(RainMap));
    expect(map.place, (latitude: 48.86, longitude: 2.35));
    expect(
      tester.getTopLeft(find.byType(RainMap)).dy,
      greaterThan(tester.getBottomLeft(find.byType(RainTimeline)).dy),
    );
    final options = tester.widget<FlutterMap>(find.byType(FlutterMap)).options;
    expect(options.interactionOptions.flags, InteractiveFlag.none);
  });

  testWidgets('a refused token: try again, no settings', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          httpClientProvider.overrideWithValue(
            MockClient((_) async => http.Response('', 401)),
          ),
          portalKeyStoreProvider.overrideWithValue(PortalKeyStore()),
          mapTilesProvider.overrideWithValue(BlankTiles()),
          meteoFranceTokenProvider.overrideWithValue('an-old-token'),
          placeProvider.overrideWith(
            (ref) => Future.value((latitude: 48.86, longitude: 2.35)),
          ),
        ],
        retry: noRetry,
        child: const MeteokApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('refused the request'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    // The user cannot change the token.
    expect(find.text('Open settings'), findsNothing);
  });

  testWidgets('the logo opens the settings', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Not set: no rain maps'), findsOneWidget);
  });

  testWidgets('no API key: no rain on the map, and a way to the settings', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byType(RainFrames), findsNothing);
    expect(find.textContaining('Enter the Météo-France API key'), findsOne);
    final settings = find.widgetWithText(TextButton, 'Settings');
    await tester.ensureVisible(settings);
    await tester.pumpAndSettle();
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('the rain of the next hour, one step after the other', (
    tester,
  ) async {
    final asked = <http.Request>[];
    await tester.pumpWidget(
      app(
        animations: true,
        map: (request) {
          asked.add(request);
          return blankRain(request);
        },
        portalKey: 'a-key',
      ),
    );
    await pumpMap(tester);
    final steps = [for (var i = 0; i < 7; i++) loopStep(i)];
    expect(asked.map((ask) => ask.headers['apikey']).toSet(), {'a-key'});
    expect(asked.map((ask) => ask.url.queryParameters['time']).toSet(), {
      for (final step in steps) '${step.toIso8601String().substring(0, 19)}Z',
    });
    expect(asked.any((ask) => ask.url.toString().contains('a-key')), isFalse);
    expect(mapTime(steps[0]), findsOneWidget);
    await tester.pump(RainFrames.stepTime);
    expect(mapTime(steps[1]), findsOneWidget);
    await tester.pump(RainFrames.stepTime * 6);
    expect(mapTime(steps[0]), findsOneWidget);
  });

  testWidgets('no animations: the rain of now only', (tester) async {
    await tester.pumpWidget(app(portalKey: 'a-key'));
    await tester.pumpAndSettle();
    expect(mapTime(firstStep), findsOneWidget);
    await tester.pump(RainFrames.stepTime * 2);
    expect(mapTime(firstStep), findsOneWidget);
    expect(find.byType(RainProgress), findsNothing);
  });

  testWidgets('a refused API key: a message and a way to the settings', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(map: (_) => http.Response('', 401), portalKey: 'an-old-key'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RainFrames), findsNothing);
    expect(find.textContaining('refused the API key'), findsOneWidget);
    final settings = find.widgetWithText(TextButton, 'Settings');
    await tester.ensureVisible(settings);
    await tester.pumpAndSettle();
    await tester.tap(settings);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('in the background, the rain map does not change', (
    tester,
  ) async {
    await tester.pumpWidget(app(animations: true, portalKey: 'a-key'));
    await pumpMap(tester);
    final binding = tester.binding;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(RainFrames.stepTime * 3);
    expect(mapTime(loopStep(0)), findsOneWidget);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump(RainFrames.stepTime);
    expect(mapTime(loopStep(1)), findsOneWidget);
  });

  testWidgets('under the settings, the rain map does not change', (
    tester,
  ) async {
    await tester.pumpWidget(app(animations: true, portalKey: 'a-key'));
    await pumpMap(tester);
    await tester.tap(find.byTooltip('Settings'));
    await pumpMoving(tester);
    await tester.pump(RainFrames.stepTime * 3);
    await tester.pageBack();
    await pumpMoving(tester);
    expect(mapTime(loopStep(0)), findsOneWidget);
  });

  testWidgets('the phone moves: the map follows it', (tester) async {
    var place = (latitude: 48.86, longitude: 2.35);
    await tester.pumpWidget(app(place: () async => place));
    await tester.pumpAndSettle();
    place = (latitude: 45.76, longitude: 4.84);
    await tester.pump(refreshPeriod);
    await tester.pumpAndSettle();
    final camera = MapCamera.of(tester.element(find.byType(TileLayer)));
    expect(camera.center.latitude, closeTo(45.76, 0.01));
    expect(camera.center.longitude, closeTo(4.84, 0.01));
  });

  testWidgets('a new reading loads the rain again, and an error keeps it', (
    tester,
  ) async {
    var images = 0;
    var works = true;
    await tester.pumpWidget(
      app(
        map: (request) {
          // Not the check of the key: 1 pixel.
          if (request.url.queryParameters['width'] != '1') images++;
          return works ? blankRain(request) : http.Response('', 500);
        },
        portalKey: 'a-key',
      ),
    );
    await pumpMap(tester);
    await tester.pump(RainFrames.stepTime * 2);
    expect(images, 7);
    works = false;
    await tester.pump(refreshPeriod);
    await pumpMap(tester);
    expect(images, 14);
    expect(find.byType(RainFrames), findsOneWidget);
  });

  testWidgets('a map that comes back does not load the rain again', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 200);
    addTearDown(tester.view.reset);
    var images = 0;
    await tester.pumpWidget(
      app(
        map: (request) {
          if (request.url.queryParameters['width'] != '1') images++;
          return blankRain(request);
        },
        portalKey: 'a-key',
      ),
    );
    await pumpMap(tester);
    final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
    Future<void> scrollTo(double pixels) async {
      list.position.jumpTo(pixels);
      await pumpMap(tester);
    }

    await scrollTo(500);
    expect(find.byType(RainFrames), findsOneWidget);
    await scrollTo(0);
    expect(find.byType(RainFrames), findsNothing);
    await scrollTo(500);
    expect(find.byType(RainFrames), findsOneWidget);
    expect(images, 7);
  });

  testWidgets('a map with no width does not fail', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(() => now),
          httpClientProvider.overrideWithValue(
            MockClient((request) async => blankRain(request)),
          ),
          mapTilesProvider.overrideWithValue(BlankTiles()),
          portalKeyProvider.overrideWithValue(PortalKey.of('a-key')),
        ],
        retry: noRetry,
        child: const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 0,
              child: RainMap(place: bordeaux, view: .now),
            ),
          ),
        ),
      ),
    );
    await pumpMap(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a step with no image: the loop goes over it, its line stays', (
    tester,
  ) async {
    final missing = loopStep(1);
    await tester.pumpWidget(
      app(
        animations: true,
        map: (request) =>
            request.url.queryParameters['time'] ==
                '${missing.toIso8601String().substring(0, 19)}Z'
            ? http.Response('', 500)
            : blankRain(request),
        portalKey: 'a-key',
      ),
    );
    await pumpMap(tester);
    expect(mapTime(loopStep(0)), findsOneWidget);
    await tester.pump(RainFrames.stepTime);
    expect(mapTime(missing), findsNothing);
    expect(mapTime(loopStep(2)), findsOneWidget);
    final lines = tester.widget<RainProgress>(find.byType(RainProgress));
    expect((lines.count, lines.shown), (7, 2));
    expect(find.textContaining('not available'), findsNothing);
  });

  testWidgets('no image at all: a line under the map, not dry weather', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(map: (_) => http.Response('', 500), portalKey: 'a-key'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(RainFrames), findsNothing);
    expect(find.textContaining('not available now'), findsOneWidget);
  });

  testWidgets('dark mode: the colors of the map do not change', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byType(TileLayer), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(TileLayer),
        matching: find.byType(ColorFiltered),
      ),
      findsNothing,
    );
  });

  testWidgets('the sources are in the settings, not on the map', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.textContaining('IGN'), findsNothing);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Plan IGN'), findsOneWidget);
    expect(find.textContaining('Rain: Météo-France'), findsOneWidget);
    expect(find.textContaining('OpenStreetMap contributors'), findsOneWidget);
  });

  testWidgets('a new key with no network: not refused', (tester) async {
    final keys = PortalKeyStore();
    await keys.save('an-old-key');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          httpClientProvider.overrideWithValue(
            MockClient((request) async {
              if (request.headers['apikey'] == 'an-old-key') {
                return http.Response('', 401);
              }
              throw http.ClientException('No network');
            }),
          ),
          portalKeyStoreProvider.overrideWithValue(keys),
          mapTilesProvider.overrideWithValue(BlankTiles()),
        ],
        retry: noRetry,
        child: const MaterialApp(
          home: Scaffold(
            body: RainMap(place: bordeaux, view: .now),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('refused the API key'), findsOneWidget);
    await keys.save('a-new-key');
    await tester.pumpAndSettle();
    // The new tries of the client.
    await tester.pump(const Duration(seconds: 5));
    expect(find.textContaining('refused the API key'), findsNothing);
  });

  testWidgets('the key field keeps only what a header accepts', (tester) async {
    final keys = PortalKeyStore();
    await tester.pumpWidget(MaterialApp(home: KeyDialog(store: keys)));
    await tester.enterText(find.byType(TextField), 'a-\u200bkey\u00e9 ');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(keys.key?.value, 'a-key');
  });

  testWidgets('seven lines, full to the step on the screen', (tester) async {
    await tester.pumpWidget(app(animations: true, portalKey: 'a-key'));
    await pumpMap(tester);
    final colors = ColorScheme.of(tester.element(find.byType(RainProgress)));
    for (final shown in [0, 1, 2, 3, 4, 5, 6, 0]) {
      expect(mapTime(loopStep(shown)), findsOneWidget);
      final lines = [
        for (final line in tester.widgetList<DecoratedBox>(
          find.descendant(
            matching: find.byType(DecoratedBox),
            of: find.byType(RainProgress),
          ),
        ))
          (line.decoration as BoxDecoration).color!,
      ];
      expect(lines, hasLength(7));
      final now = lines.removeAt(3);
      final full = [for (final line in lines) line == colors.inversePrimary];
      final before = shown < 3 ? shown + 1 : shown;
      expect(full, [for (var i = 0; i < 6; i++) i < before || shown == 6]);
      // The line of now has its own color, full or not.
      expect(now == RainProgress.nowColor, shown >= 3);
      expect(lines, isNot(contains(now)));
      await tester.pump(RainFrames.stepTime);
    }
  });

  testWidgets('the empty lines show on the light map, in the two themes', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: const RainProgress(count: 7, shown: 0),
          theme: appTheme(brightness: brightness, seed: AppLogo.color),
        ),
      );
      await tester.pumpAndSettle();
      final [full, ..., empty] = [
        for (final line in tester.widgetList<DecoratedBox>(
          find.descendant(
            matching: find.byType(DecoratedBox),
            of: find.byType(RainProgress),
          ),
        ))
          Color.alphaBlend(
            (line.decoration as BoxDecoration).color!,
            const Color(0xFFFFFFFF),
          ).computeLuminance(),
      ];
      expect(empty, lessThan(0.15));
      expect(full, greaterThan(0.4));
    }
  });

  testWidgets('the images come one after the other: always seven lines', (
    tester,
  ) async {
    Widget frames(Set<int> loaded) => MaterialApp(
      home: RainFrames(
        view: RainView.now,
        frames: [
          for (var i = 0; i < 7; i++)
            (
              image: loaded.contains(i)
                  ? blankRain(http.Request('GET', Uri())).bodyBytes
                  : null,
              time: loopStep(i),
            ),
        ],
      ),
    );
    (int, int) lines() {
      final lines = tester.widget<RainProgress>(find.byType(RainProgress));
      return (lines.count, lines.shown);
    }

    await tester.pumpWidget(frames({3}));
    expect(lines(), (7, 3));
    await tester.pump(RainFrames.stepTime);
    expect(lines(), (7, 3));
    await tester.pumpWidget(frames({0, 3}));
    expect(lines(), (7, 0));
    await tester.pump(RainFrames.stepTime);
    expect(lines(), (7, 3));
    await tester.pump(RainFrames.stepTime);
    expect(lines(), (7, 0));
  });

  testWidgets('the time: its icon, at the same place on the three maps', (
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
      await tester.pumpAndSettle();
      final time = find.descendant(
        of: find.byType(RainFrames),
        matching: find.byIcon(icon),
      );
      // The same icon is on the button of the view.
      expect(find.byIcon(icon), findsAtLeast(2));
      places.add(
        tester.getTopLeft(time) - tester.getTopLeft(find.byType(FlutterMap)),
      );
    }
    expect(places, hasLength(1));
  });

  for (final (view, zoom, hours) in [('+24 h', 6, 12), ('+48 h', 5, 36)]) {
    testWidgets('$view: one image of AROME, $hours hours after now', (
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
      asked.clear();
      await tester.tap(find.text(view));
      await tester.pumpAndSettle();
      expect(asked.map((ask) => ask.path).toSet(), {
        '/public/arome/1.0/wms/MF-NWP-HIGHRES-AROME-001-FRANCE-WMS/GetMap',
      });
      final image = asked.singleWhere(
        (ask) => ask.queryParameters['width'] != '1',
      );
      // AROME has an image for each full hour: 14:00, and not 14:32.
      final time = DateTime.utc(2026, 12, 10, 14 + hours);
      expect(DateTime.parse(image.queryParameters['time']!), time);
      expect(
        find.descendant(
          of: find.byType(RainFrames),
          matching: find.text(dayClock(time)),
        ),
        findsOneWidget,
      );
      expect(find.byType(RainProgress), findsNothing);
      final map = tester.element(find.byType(TileLayer));
      expect(MapCamera.of(map).zoom, zoom);
    });
  }

  testWidgets('the largest map: the rain is around the place', (tester) async {
    late Uri image;
    await tester.pumpWidget(
      app(
        hours: dryDays,
        map: (request) {
          image = request.url;
          return blankRain(request);
        },
        portalKey: 'a-key',
      ),
    );
    await pumpMap(tester);
    await tester.tap(find.text('+48 h'));
    await tester.pumpAndSettle();

    // The middle of the image is the place: the rain is not moved there.
    final [south, west, north, east] = [
      for (final side in image.queryParameters['bbox']!.split(','))
        double.parse(side),
    ];
    expect((south + north) / 2, moreOrLessEquals(48.86, epsilon: 1e-6));
    expect((west + east) / 2, moreOrLessEquals(2.35, epsilon: 1e-6));
    final camera = MapCamera.of(tester.element(find.byType(TileLayer)));
    expect(camera.center.latitude, closeTo(48.86, 0.01));
    // The map rounds its sides to a pixel: 0.044 degree.
    expect(west, closeTo(camera.visibleBounds.west, 0.044));
    expect(east, closeTo(camera.visibleBounds.east, 0.044));
    // At the place, a degree has the same size on the image and on the map.
    const step = 0.01;
    final up = camera.projectAtZoom(const LatLng(48.86 + step, 2.35));
    final middle = camera.projectAtZoom(const LatLng(48.86, 2.35));
    expect(
      RainMap.height * step / (north - south),
      moreOrLessEquals(middle.dy - up.dy, epsilon: 1e-3),
    );
  });

  testWidgets('a key that does not open AROME: the map of now works', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        hours: dryDays,
        map: (request) => request.url.path.startsWith('/public/arome/')
            ? http.Response('', 403)
            : blankRain(request),
        portalKey: 'a-key',
      ),
    );
    await pumpMap(tester);
    expect(find.textContaining('refused the API key'), findsNothing);
    expect(find.byType(RainFrames), findsOneWidget);
    await tester.tap(find.text('+48 h'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('refused the API key for AROME.'),
      findsOneWidget,
    );
    expect(find.byType(RainFrames), findsNothing);
  });

  testWidgets('the rain covers the map exactly', (tester) async {
    await tester.pumpWidget(app(portalKey: 'a-key'));
    await pumpMap(tester);
    final rain = find.descendant(
      of: find.byType(RainFrames),
      matching: find.byType(Image),
    );
    expect(tester.getRect(rain), tester.getRect(find.byType(FlutterMap)));
  });
}
