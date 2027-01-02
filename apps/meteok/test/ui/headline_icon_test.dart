import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/rain/graph_hours.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/rain/rain_forecast.dart';
import 'package:meteok/src/ui/headline_icon.dart';
import 'package:shared_testing/support/test_phone.dart';

import '../support/screen_alone.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10, 21);

  Widget icon(HeadlineSign sign) {
    return screenAlone(
      Center(
        child: HeadlineIcon(
          level: RainLevel.light,
          sign: sign,
        ),
      ),
    );
  }

  test(
    'the next hour: a sign for each case',
    () {
      for (final (summary, day, night) in [
        (const ForecastEnded(), HeadlineSign.unknown, HeadlineSign.unknown),
        (NoRain(until: now), HeadlineSign.dryDay, HeadlineSign.dryNight),
        (
          RainNow(level: RainLevel.light, until: now),
          HeadlineSign.rainNow,
          HeadlineSign.rainNow,
        ),
        (
          RainSoon(level: RainLevel.light, starts: now),
          HeadlineSign.rainLater,
          HeadlineSign.rainLater,
        ),
      ]) {
        expect(summarySign(summary, sunIsUp: true), day);
        expect(
          summarySign(summary, sunIsUp: false),
          night,
        );
      }
    },
  );

  test(
    '24 hours: an hour that is not known is not a dry hour',
    () {
      HeadlineSign sign(
        List<RainLevel> hours, {
        bool sunIsUp = true,
      }) {
        return daySign(
          DayForecast(
            hours: GraphHours(
              end: now.add(const Duration(hours: 2)),
              start: now,
              times: const [],
            ),
            steps: [
              for (final (i, level) in hours.indexed)
                RainStep(
                  end: now.add(Duration(hours: i + 1)),
                  level: level,
                  start: now.add(Duration(hours: i)),
                ),
            ],
          ),
          sunIsUp: sunIsUp,
        );
      }

      const dry = RainLevel.dry;
      expect(sign([dry, dry]), HeadlineSign.dryDay);
      expect(
        sign([dry, dry], sunIsUp: false),
        HeadlineSign.dryNight,
      );
      expect(sign([dry]), HeadlineSign.unknown);
      expect(sign([]), HeadlineSign.unknown);
      // Also for the rain of this hour: the view is a forecast.
      expect(
        sign([RainLevel.heavy]),
        HeadlineSign.rainLater,
      );
    },
  );

  testWidgets(
    'each sign moves, but the one of no forecast',
    (tester) async {
      for (final sign in HeadlineSign.values) {
        await tester.pumpWidget(icon(sign));
        await tester.pump(const Duration(seconds: 1));
        expect(
          tester.hasRunningAnimations,
          sign != HeadlineSign.unknown,
          reason: sign.name,
        );
        expect(
          tester.getSize(find.byType(HeadlineIcon)),
          const Size.square(HeadlineIcon.size),
        );
      }
    },
  );

  test(
    'stronger rain: more drops, that fall faster',
    () {
      const levels = [RainLevel.light, RainLevel.moderate, RainLevel.heavy];
      for (var i = 1; i < levels.length; i++) {
        final (weak, strong) = (levels[i - 1], levels[i]);
        expect(
          dropsOf(strong),
          greaterThan(dropsOf(weak)),
        );
        expect(
          loopOf(HeadlineSign.rainNow, strong),
          lessThan(loopOf(HeadlineSign.rainNow, weak) ?? fail('The rain moves')),
        );
      }
    },
  );

  testWidgets(
    'with the animations off, no sign moves',
    (tester) async {
      for (final sign in HeadlineSign.values) {
        // The setting changes while the icon moves.
        phone.animations = true;
        await tester.pumpWidget(icon(sign));
        await tester.pump();
        expect(
          tester.hasRunningAnimations,
          sign != HeadlineSign.unknown,
          reason: sign.name,
        );
        phone.animations = false;
        await tester.pumpWidget(icon(sign));
        await tester.pump();
        expect(
          tester.hasRunningAnimations,
          isFalse,
          reason: sign.name,
        );
      }
    },
  );
}
