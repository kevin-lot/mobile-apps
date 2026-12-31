import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/progress_play_button.dart';

void main() {
  Widget ring(
    double fraction, {
    bool reduceMotion = false,
  }) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Center(
          child: ProgressRing(
            fraction: fraction,
            size: 40,
          ),
        ),
      ),
    );
  }

  double shown(WidgetTester tester) {
    return (tester
                .widget<CustomPaint>(
                  find.descendant(
                    matching: find.byType(CustomPaint),
                    of: find.byType(ProgressRing),
                  ),
                )
                .painter
            as RingPainter)
        .fraction;
  }

  testWidgets(
    'the ring glides to a new fraction',
    (tester) async {
      await tester.pumpWidget(ring(0.2));
      expect(shown(tester), 0.2);

      await tester.pumpWidget(ring(0.8));
      await tester.pump(ProgressRing.glide ~/ 2);
      expect(
        shown(tester),
        inExclusiveRange(0.2, 0.8),
      );

      await tester.pumpAndSettle();
      expect(shown(tester), 0.8);
    },
  );

  testWidgets(
    'without animations, it jumps',
    (tester) async {
      await tester.pumpWidget(ring(0.2, reduceMotion: true));
      await tester.pumpWidget(ring(0.8, reduceMotion: true));
      await tester.pump();
      expect(shown(tester), 0.8);
    },
  );
}
