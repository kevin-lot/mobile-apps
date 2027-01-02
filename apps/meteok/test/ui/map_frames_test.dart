import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/app_logo.dart';
import 'package:meteok/src/ui/map_frames.dart';
import 'package:meteok/src/ui/rain_view.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:shared_testing/frames.dart';
import 'package:shared_ui/app_theme.dart';

import '../support/meteok.dart';

void main() {
  /// Seven steps, with an image for those of [loaded].
  Widget frames({Set<int> loaded = const {0, 1, 2, 3, 4, 5, 6}}) {
    return MapFrames(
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
    );
  }

  Widget page({
    Widget? map,
    ThemeData? theme,
  }) {
    return MaterialApp(
      home: map ?? frames(),
      localizationsDelegates: meteokTextsDelegates,
      theme: theme,
    );
  }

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
                  child: frames(),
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
    'seven lines, full to the step on the screen',
    (tester) async {
      await tester.pumpWidget(
        page(
          theme: appTheme(
            brightness: Brightness.light,
            seed: AppLogo.color,
          ),
        ),
      );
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
      void expectShown(int shown) {
        final lines = tester.widget<MapProgress>(find.byType(MapProgress));
        expect(lines.count, 7);
        expect(lines.shown, shown);
      }

      await tester.pumpWidget(page(map: frames(loaded: {3})));
      expectShown(3);
      await tester.pump(MapFrames.stepTime);
      expectShown(3);
      await tester.pumpWidget(page(map: frames(loaded: {0, 3})));
      expectShown(0);
      await tester.pump(MapFrames.stepTime);
      expectShown(3);
      await tester.pump(MapFrames.stepTime);
      expectShown(0);
    },
  );

  testWidgets(
    'in the background, the map does not change',
    (
      tester,
    ) async {
      await tester.pumpWidget(page());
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
    'under another page, the map does not change',
    (
      tester,
    ) async {
      await tester.pumpWidget(page());
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(navigator.push(MaterialPageRoute<void>(builder: (_) => const SizedBox())));
      await tester.settle();
      await tester.pump(MapFrames.stepTime * 3);
      navigator.pop();
      await tester.settle();
      expect(mapTime(loopStep(0)), findsOneWidget);
    },
  );
}
