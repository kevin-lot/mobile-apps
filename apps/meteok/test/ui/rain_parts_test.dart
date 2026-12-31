import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/rain/graph_hours.dart';
import 'package:meteok/src/rain/rain_forecast.dart';
import 'package:meteok/src/ui/headline_icon.dart';
import 'package:meteok/src/ui/rain_colors.dart';
import 'package:meteok/src/ui/rain_icons.dart';
import 'package:meteok/src/ui/rain_parts.dart';
import 'package:meteok/src/ui/texts.dart';

/// About the curve of Android 14 at 200%: a small text grows more.
class _LargestText extends TextScaler {
  const _LargestText();

  @override
  double get textScaleFactor {
    return 2;
  }

  @override
  double scale(double fontSize) {
    return fontSize <= 14 ? fontSize * 26 / 14 : 26 + (fontSize - 14) * 0.75;
  }
}

void main() {
  final start = DateTime.utc(2026, 12, 10, 21);

  /// One hour for each of [levels], from [start].
  Widget graph(
    List<RainLevel> levels, {
    required DateTime now,
  }) {
    DateTime hour(int i) {
      return start.add(Duration(hours: i));
    }

    final end = hour(levels.length);
    return MaterialApp(
      home: Center(
        child: RainGraph(
          hours: GraphHours(
            end: end,
            start: start,
            times: [start, end],
          ),
          now: now,
          steps: [
            for (final (i, level) in levels.indexed)
              RainStep(
                end: hour(i + 1),
                level: level,
                start: hour(i),
              ),
          ],
        ),
      ),
      localizationsDelegates: meteokTextsDelegates,
    );
  }

  testWidgets(
    'the largest text: the chip is not cut',
    (tester) async {
      const chip = InfoChip(
        icon: Icons.schedule,
        text: '22:55',
        words: '',
      );
      Headline headline(InfoChip? chip) {
        return Headline(
          chip: chip,
          icon: const HeadlineIcon(
            level: RainLevel.light,
            sign: HeadlineSign.rainLater,
          ),
          text: 'Rain in 5 h',
        );
      }

      Future<double> height(
        Widget child,
        Type part,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(textScaler: _LargestText()),
              child: Center(child: child),
            ),
            localizationsDelegates: meteokTextsDelegates,
          ),
        );
        return tester.getSize(find.byType(part)).height;
      }

      final free = await height(chip, InfoChip);
      expect(
        await height(headline(chip), InfoChip),
        free,
      );
      final full = await height(headline(chip), Headline);
      // The same height with no chip: the map does not move.
      expect(
        await height(headline(null), Headline),
        full,
      );
    },
  );

  testWidgets(
    'stronger rain: a higher bar, in a slot of one height',
    (
      tester,
    ) async {
      await tester.pumpWidget(graph(RainLevel.values, now: start));
      await tester.pumpAndSettle();
      final heights = <double>[];
      for (var i = 0; i < RainLevel.values.length; i++) {
        final slot = find.byType(RainBar).at(i);
        expect(
          tester.getSize(slot).height,
          RainGraph.barHeight,
        );
        final boxes = find.descendant(
          matching: find.byType(DecoratedBox),
          of: slot,
        );
        // The slot, then its rain: at the bottom.
        expect(
          tester.getBottomLeft(boxes.last),
          tester.getBottomLeft(boxes.first),
        );
        heights.add(tester.getSize(boxes.last).height);
      }
      expect(heights.first, 0);
      expect(heights.last, RainGraph.barHeight);
      for (var i = 1; i < heights.length; i++) {
        expect(heights[i], greaterThan(heights[i - 1]));
      }
    },
  );

  test(
    'stronger rain is darker, in the light and the dark theme',
    () {
      for (final brightness in Brightness.values) {
        final colors = ColorScheme.fromSeed(
          brightness: brightness,
          seedColor: const Color(0xFF2A4C7C),
        );
        final light = [
          for (final level in RainLevel.values)
            if (level.isWet) levelColor(level, colors).computeLuminance(),
        ];
        expect(light, hasLength(3));
        expect(light[0], greaterThan(light[1]));
        expect(light[1], greaterThan(light[2]));
      }
    },
  );

  testWidgets(
    'a bar has the color of its rain on the map; paler in the past',
    (
      tester,
    ) async {
      Color? fill(bool past) {
        final boxes = find.descendant(
          matching: find.byType(DecoratedBox),
          of: find.byWidgetPredicate((w) => w is RainBar && w.past == past),
        );
        return (tester.widget<DecoratedBox>(boxes.last).decoration as BoxDecoration).color;
      }

      await tester.pumpWidget(
        graph(
          [
            RainLevel.moderate,
            RainLevel.moderate,
          ],
          now: start.add(const Duration(hours: 1)),
        ),
      );
      expect(
        fill(false),
        rainLevelColor(RainLevel.moderate),
      );
      expect(
        fill(true)?.a,
        lessThan(rainLevelColor(RainLevel.moderate).a),
      );
    },
  );
}
