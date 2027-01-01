import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/key_source.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/rain/arome.dart';
import 'package:meteok/src/rain/rainbow_client.dart';
import 'package:meteok/src/ui/base_map.dart';
import 'package:meteok/src/ui/map_frames.dart';
import 'package:meteok/src/ui/mercator_overlay_image.dart';
import 'package:meteok/src/ui/rain_colors.dart';
import 'package:meteok/src/ui/rain_map.dart';
import 'package:meteok/src/ui/rain_view.dart';
import 'package:meteok/src/ui/rain_words.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:shared_storage/secret_storage.dart';

import '../blank_tiles.dart';
import '../forecasts.dart';
import '../places.dart';
import '../support/meteok.dart';

void main() {
  setUpMeteok();

  /// The map of [view], alone on a page. It follows [place].
  Widget rainMap({
    ValueListenable<Place>? place,
    RainView view = .now,
  }) {
    return Scaffold(
      body: ValueListenableBuilder(
        builder: (_, place, _) => RainMap(place: place, view: view),
        valueListenable: place ?? ValueNotifier(paris),
      ),
    );
  }

  /// A new reading of the forecast.
  void readAgain(WidgetTester tester) {
    ProviderScope.containerOf(tester.element(find.byType(RainMap))).invalidate(snapshotProvider);
  }

  testWidgets(
    'the rain of the next hour, one step after the other',
    (
      tester,
    ) async {
      final asked = <http.Request>[];
      await tester.pumpWidget(
        app(
          animations: true,
          screen: rainMap(),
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
    'no animations: the rain of now only',
    (tester) async {
      await tester.pumpWidget(app(screen: rainMap()));
      await tester.pumpAndSettle();
      await pumpMap(tester);
      expect(mapTime(firstStep), findsOneWidget);
      await tester.pump(MapFrames.stepTime * 2);
      expect(mapTime(firstStep), findsOneWidget);
      expect(find.byType(MapProgress), findsNothing);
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
          screen: rainMap(),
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
          screen: rainMap(),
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
    'a closed connection is not dry weather',
    (tester) async {
      await tester.pumpWidget(
        app(
          screen: rainMap(),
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
    'a tile that failed is asked again at the next reading',
    (
      tester,
    ) async {
      var works = false;
      await tester.pumpWidget(
        app(
          screen: rainMap(),
          tiles: (request) => works ? blankRain(request) : http.Response('', 404),
        ),
      );
      await pumpMap(tester);
      expect(
        find.textContaining('not available now'),
        findsOneWidget,
      );
      works = true;
      readAgain(tester);
      await pumpMap(tester);
      expect(
        find.textContaining('not available now'),
        findsNothing,
      );
      expect(rainTime, findsOneWidget);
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
          screen: rainMap(),
          snapshot: () => http.Response(jsonEncode(snapshotJson(time)), 200),
          tiles: (request) {
            asked.add(request.url.path);
            return works ? blankRain(request) : http.Response('', 500);
          },
        ),
      );
      Future<void> read() async {
        asked.clear();
        readAgain(tester);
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
    'an image that another one replaced does not count',
    (
      tester,
    ) async {
      final old = Completer<void>();
      var time = firstStep;
      await tester.pumpWidget(
        app(
          screen: rainMap(),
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
      readAgain(tester);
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
    'a tile that left the map does not stop its step',
    (
      tester,
    ) async {
      final place = ValueNotifier(paris);
      addTearDown(place.dispose);
      var moved = false;
      final oldTiles = <String>{};
      await tester.pumpWidget(
        app(
          screen: rainMap(place: place),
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
      place.value = placeAt(latitude: 43.3, longitude: -11);
      moved = true;
      await pumpMap(tester);
      expect(mapTime(loopStep(3)), findsOneWidget);
    },
  );

  testWidgets(
    'dark mode: the colors of the map do not change',
    (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await tester.pumpWidget(app(screen: rainMap()));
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

  for (final (view, zoom, hours) in [(RainView.plus24, 6, 12), (RainView.plus48, 5, 36)]) {
    testWidgets(
      '${view.name}: the rain of AROME, $hours hours after now',
      (
        tester,
      ) async {
        final asked = <Uri>[];
        await tester.pumpWidget(
          app(
            map: (request) {
              asked.add(request.url);
              return blankRain(request);
            },
            portalKey: 'a-key',
            screen: rainMap(view: view),
          ),
        );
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
    'the rain covers the map, and has its place on it',
    (
      tester,
    ) async {
      // A phone: the zone of AROME is not as wide as the default screen.
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 1200);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(portalKey: 'a-key', screen: rainMap()));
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

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          portalKey: 'a-key',
          screen: rainMap(view: .plus48),
        ),
      );
      await pumpMap(tester);
      final image = rain(find.byType(MercatorOverlayImage));
      final zone = tester.widget<MercatorOverlayImage>(image).bounds;
      final map = MapCamera.of(tester.element(image));
      // A tall map goes out of the zone of AROME: the rain covers the rest.
      expect(zone, aromeZone(map.visibleBounds));
    },
  );

  testWidgets(
    'out of the zone of AROME: a map with no rain, no problem',
    (
      tester,
    ) async {
      final place = ValueNotifier(placeAt(latitude: 40.71, longitude: -74.01));
      addTearDown(place.dispose);
      var asked = 0;
      await tester.pumpWidget(
        app(
          map: (request) {
            // Not the small image that checks the key.
            if (request.url.queryParameters['bbox'] != '46.0,2.0,46.01,2.01') {
              asked++;
            }
            return blankRain(request);
          },
          portalKey: 'a-key',
          screen: rainMap(place: place, view: .plus24),
        ),
      );
      await pumpMap(tester);
      await tester.pumpAndSettle();
      const failed = 'The rain on the map is not available now.';
      expect(asked, 0);
      expect(mapLoader, findsNothing);
      expect(rainTime, findsOneWidget);
      expect(find.text(failed), findsNothing);

      place.value = paris;
      await pumpMap(tester);
      await tester.pumpAndSettle();
      expect(asked, 1);
      expect(mapLoader, findsNothing);
      expect(rainTime, findsOneWidget);
    },
  );

  testWidgets(
    'a new key with no network: not refused',
    (tester) async {
      final keys = ApiKeyStore.portal(MemorySecretStorage());
      await keys.save('an-old-key');
      await tester.pumpWidget(
        app(
          keys: keys,
          map: (request) {
            if (request.headers['apikey'] == 'an-old-key') return http.Response('', 401);
            throw http.ClientException('No network');
          },
          screen: Column(
            children: [
              // What the card of the key shows, at the top of the screen.
              Consumer(
                builder: (context, ref, _) => Text(switch (ref.watch(portalKeyRefusedProvider)) {
                  AsyncData(value: true) => 'refused',
                  _ => 'accepted',
                }),
              ),
              // A map fills the height that it gets.
              Expanded(child: rainMap(view: .plus24)),
            ],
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
    'a map with no width does not fail',
    (tester) async {
      await tester.pumpWidget(
        app(
          screen: Center(
            child: SizedBox(width: 0, child: rainMap()),
          ),
        ),
      );
      await pumpMap(tester);
      expect(tester.takeException(), isNull);
    },
  );
}
