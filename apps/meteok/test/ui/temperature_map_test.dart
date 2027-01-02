import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/rain/arome.dart';
import 'package:meteok/src/temperature/temperature_client.dart';
import 'package:meteok/src/ui/map_frames.dart';
import 'package:meteok/src/ui/rain_view.dart';
import 'package:meteok/src/ui/temperature_map.dart';
import 'package:shared_testing/support/real_time_tester.dart';
import 'package:shared_testing/support/test_phone.dart';

import '../support/forecasts.dart';
import '../support/meteok.dart';
import '../support/places.dart';

void main() {
  setUpMeteok();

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

  DateTime shownStep(int step) {
    return firstStep.add(Duration(minutes: 30 * step));
  }

  /// The map of [view], alone on a page. It follows [place] and [time].
  Widget temperatureMap({
    ValueListenable<Place>? place,
    ValueListenable<DateTime>? time,
    RainView view = .now,
  }) {
    final places = place ?? ValueNotifier(paris);
    final times = time ?? ValueNotifier(now);
    return Scaffold(
      body: ListenableBuilder(
        builder: (_, _) => TemperatureMap(
          model: view == .now ? .aromePi : .arome,
          place: places.value,
          steps: switch (view.period) {
            final period? => [period.middle(times.value)],
            null => nextHoursSteps(times.value),
          },
          view: view,
        ),
        listenable: Listenable.merge([places, times]),
      ),
    );
  }

  /// Waits until [count] steps have their grid: the engine draws it in real time.
  Future<void> waitForGrids(
    WidgetTester tester,
    int count,
  ) {
    return tester.waitUntil(
      '$count grids on the map',
      () => tester.widget<MapFrames>(find.byType(MapFrames)).frames.where((frame) => frame.isReady).length == count,
    );
  }

  testWidgets(
    'one step after the other, to 3 hours',
    (
      tester,
    ) async {
      phone.animations = true;
      await tester.pumpWidget(
        app(
          map: temperatures,
          portalKey: 'a-key',
          screen: temperatureMap(),
        ),
      );
      await waitForGrids(tester, 7);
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
      phone.animations = true;
      await tester.pumpWidget(
        app(
          map: (request) => isStep(request, 5) ? http.Response('', 500) : temperatures(request),
          portalKey: 'a-key',
          screen: temperatureMap(),
        ),
      );
      await waitForGrids(tester, 6);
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
      final place = ValueNotifier(paris);
      addTearDown(place.dispose);
      var answer = Completer<void>()..complete();
      phone.animations = true;
      await tester.pumpWidget(
        app(
          map: (request) async {
            if (!isStep(request, 0)) await answer.future;
            return temperatures(request);
          },
          portalKey: 'a-key',
          screen: temperatureMap(place: place),
        ),
      );
      await waitForGrids(tester, 7);
      Future<Set<int>> loop() async {
        final seen = <int>{};
        for (var i = 0; i < 7; i++) {
          seen.add(tester.widget<MapProgress>(find.byType(MapProgress)).shown);
          await tester.pump(MapFrames.stepTime);
        }
        return seen;
      }

      expect(await loop(), hasLength(7));
      place.value = placeAt(latitude: 44.84, longitude: -0.58);
      answer = Completer<void>();
      await pumpMap(tester);
      await waitForGrids(tester, 1);
      // Only the first step has the grid of the new place.
      expect(await loop(), {0});
      answer.complete();
      await waitForGrids(tester, 7);
      expect(await loop(), hasLength(7));
    },
  );

  testWidgets(
    'out of the zone of AROME: a map with no grid, no problem',
    (
      tester,
    ) async {
      final place = ValueNotifier(placeAt(latitude: 40.71, longitude: -74.01));
      addTearDown(place.dispose);
      var asked = 0;
      await tester.pumpWidget(
        app(
          map: (request) {
            if (request.url.path.contains('/wcs/')) asked++;
            return temperatures(request);
          },
          portalKey: 'a-key',
          screen: temperatureMap(place: place, view: .plus24),
        ),
      );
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

      place.value = paris;
      await tester.waitFor(grid);
      await tester.pumpAndSettle();
      expect(asked, 1);
      expect(mapLoader, findsNothing);
      expect(grid, findsOneWidget);
    },
  );

  for (final change in ['place', 'time']) {
    testWidgets(
      'a new $change with no grid: the old grid goes',
      (
        tester,
      ) async {
        final place = ValueNotifier(paris);
        addTearDown(place.dispose);
        final time = ValueNotifier(now);
        addTearDown(time.dispose);
        var fails = false;
        await tester.pumpWidget(
          app(
            map: (request) =>
                fails && request.url.path.contains('/wcs/') ? http.Response('', 500) : temperatures(request),
            portalKey: 'a-key',
            screen: temperatureMap(place: place, time: time, view: .plus24),
          ),
        );
        await waitForGrids(tester, 1);
        final grid = find.descendant(
          matching: find.byType(CustomPaint),
          of: find.byType(TemperatureLayer),
        );
        const failed = 'The temperature is not available now.';
        expect(grid, findsOneWidget);
        expect(find.text(failed), findsNothing);

        fails = true;
        if (change == 'place') {
          place.value = placeAt(latitude: 44.84, longitude: -0.58);
        }
        if (change == 'time') time.value = now.add(const Duration(hours: 1));
        await pumpMap(tester);
        expect(find.text(failed), findsOneWidget);
        expect(grid, findsNothing);

        fails = false;
        ProviderScope.containerOf(tester.element(find.byType(TemperatureMap))).invalidate(portalKeyRefusedProvider);
        await waitForGrids(tester, 1);
        expect(find.text(failed), findsNothing);
        expect(grid, findsOneWidget);
      },
    );
  }
}
