import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/rain/rainbow_client.dart';
import 'package:meteok/src/ui/day_view.dart';
import 'package:meteok/src/ui/rain_parts.dart';
import 'package:meteok/src/ui/rain_words.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:shared_result/testing.dart';

import '../forecasts.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10, 21, 40);

  /// The view of the next 24 hours, with the rain of each one.
  Widget view(
    List<num?> rain, {
    RainPeriod period = RainPeriod.plus24,
  }) {
    final forecast = valueOf(
      parseHours(
        hoursJson(
          rain,
          start: period.start(now),
        ),
      ),
    );
    return MaterialApp(
      home: Scaffold(
        body: DayView(
          day: forecast.day(period, now),
          now: now,
          period: period,
          place: 'Paris',
          sunIsUp: false,
          updated: forecast.updated,
        ),
      ),
      localizationsDelegates: meteokTextsDelegates,
    );
  }

  testWidgets(
    'a time each 6 hours, under its bar',
    (tester) async {
      await tester.pumpWidget(view(List.filled(24, 0)));
      for (final hour in [6, 12, 18]) {
        final time = RainPeriod.plus24.start(now).add(Duration(hours: hour));
        // The left of the bar that starts at this hour.
        final bar = tester.getTopLeft(find.byType(RainBar).at(hour));
        expect(
          tester.getCenter(find.text(clock(time))).dx,
          moreOrLessEquals(bar.dx, epsilon: 1),
        );
      }
    },
  );

  testWidgets(
    'hours with no value: a gap, and not a dry day',
    (tester) async {
      await tester.pumpWidget(view(List.filled(24, 0)));
      // From 21:40 to 21:00: not 24 hours.
      expect(
        find.text('No rain for 23 h'),
        findsOneWidget,
      );
      final bar = tester.getTopLeft(find.byType(RainBar).at(20));
      await tester.pumpWidget(
        view(
          [...List.filled(14, 0), null, null, ...List.filled(8, 0)],
        ),
      );
      expect(
        find.text('Some hours are missing'),
        findsOneWidget,
      );
      expect(find.byType(RainBar), findsNWidgets(22));
      // The bar of this hour keeps its place.
      final moved = tester.getTopLeft(find.byType(RainBar).at(18));
      expect(
        moved.dx,
        moreOrLessEquals(bar.dx, epsilon: 0.1),
      );
    },
  );

  testWidgets(
    'the headline: when the rain starts',
    (tester) async {
      for (final (dry, text) in [
        (0, 'Rain this hour'),
        // 20 minutes: not "0 h".
        (1, 'Rain in 1 h'),
        (6, 'Rain in 5 h'),
      ]) {
        await tester.pumpWidget(
          view(
            [...List.filled(dry, 0), 1, null, ...List.filled(22 - dry, 0)],
          ),
        );
        expect(find.text(text), findsOneWidget);
      }
    },
  );

  testWidgets(
    'the second period with no rain: nothing on the first',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        view(
          List.filled(24, 0),
          period: RainPeriod.plus48,
        ),
      );
      expect(find.text('No rain'), findsOneWidget);
    },
  );
}
