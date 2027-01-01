import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/rain/rainbow_client.dart';
import 'package:meteok/src/ui/hour_view.dart';
import 'package:meteok/src/ui/rain_parts.dart';
import 'package:meteok/src/ui/rain_words.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:shared_result/testing.dart';

import '../forecasts.dart';

void main() {
  final time = firstStep.add(const Duration(minutes: 2));

  /// The view at [now], with the rain in mm/h of each step.
  Widget view({
    DateTime? now,
    List<num> rain = const [0, 0, 5, 5, 1, 0, 0, 0, 0],
  }) {
    return MaterialApp(
      home: Scaffold(
        body: HourView(
          forecast: valueOf(parseMinutes(minutesJson(rain), updated: firstStep)),
          now: now ?? time,
          place: 'Paris',
          sunIsUp: false,
        ),
      ),
      localizationsDelegates: meteokTextsDelegates,
    );
  }

  /// The times under the graph, from left to right.
  final graphTimes = find.descendant(
    matching: find.byType(Text),
    of: find.byType(GraphFrame),
  );

  testWidgets(
    'the graph: its start and its end under it, and '
    'the steps that ended are paler',
    (tester) async {
      final later = firstStep.add(const Duration(minutes: 12));
      await tester.pumpWidget(view(now: later));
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
    'the graph has a text for a screen reader',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(view());
      expect(
        find.bySemanticsLabel(RegExp('^From .*moderate rain until')),
        findsOneWidget,
      );
      semantics.dispose();
    },
  );

  testWidgets(
    'no rain at all: the dry sentence',
    (tester) async {
      await tester.pumpWidget(view(rain: List.filled(9, 0)));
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
}
