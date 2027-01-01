import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/texts.dart';
import 'package:shared_ui/tip_parts.dart';
import 'package:shared_ui/tips_page.dart';

void main() {
  group(
    'the time of a tip',
    () {
      test(
        'a progress goes from 0 to 1, and stays there',
        () {
          double at(double seconds) {
            return TipTime(seconds).progress(from: 1, to: 2);
          }

          expect(
            [at(0), at(1), at(2), at(9)],
            [0, 0, 1, 1],
          );
          expect(at(1.2), lessThan(0.2));
          expect(at(1.8), greaterThan(0.8));
        },
      );

      test(
        'the ring of a long press fills, then goes away',
        () {
          double at(double seconds) {
            return TipTime(seconds).hold(from: 1);
          }

          expect(
            [at(0.9), at(1), at(1.75), at(2)],
            [0, 0, 1, 0],
          );
        },
      );

      test(
        'visible: between the two times only',
        () {
          double at(double seconds) {
            return TipTime(seconds).visible(from: 1, to: 3);
          }

          expect(
            [at(0.5), at(1), at(2), at(3), at(4)],
            [0, 0, 1, 0, 0],
          );
        },
      );
    },
  );

  testWidgets(
    'scenes: one after the other, each from its own start',
    (tester) async {
      Future<void> pump(double seconds) {
        return tester.pumpWidget(
          MaterialApp(
            home: TipScenes(
              TipTime(seconds),
              scenes: [
                TipScene(
                  builder: (time) => Text('first at ${time.seconds}'),
                  seconds: 2,
                ),
                TipScene(
                  builder: (time) => Text('second at ${time.seconds}'),
                  seconds: 3,
                ),
              ],
            ),
          ),
        );
      }

      await pump(1);
      expect(
        find.text('first at 1.0'),
        findsOneWidget,
      );
      await pump(2);
      expect(
        find.text('second at 0.0'),
        findsOneWidget,
      );
      await pump(4);
      expect(
        find.text('second at 2.0'),
        findsOneWidget,
      );
      await pump(5);
      expect(find.byType(Text), findsNothing);
    },
  );

  group(
    'the page',
    () {
      Tip tip(String name) {
        return Tip(
          builder: (time) => Text('$name at ${time.seconds.toStringAsFixed(1)}'),
          duration: const Duration(seconds: 2),
          still: const TipTime(1.5),
          text: 'What $name does',
          title: name,
        );
      }

      Future<void> pump(WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: TipsPage(tips: [tip('Hold'), tip('Swipe')]),
            localizationsDelegates: sharedTextsDelegates,
          ),
        );
      }

      testWidgets(
        'a tip with many views draws its own frames',
        (tester) async {
          Future<void> pumpTip({required bool isFramed}) {
            return tester.pumpWidget(
              MaterialApp(
                home: TipsPage(
                  key: ValueKey(isFramed),
                  tips: [
                    Tip(
                      builder: (_) => const Text('The picture'),
                      duration: const Duration(seconds: 2),
                      isFramed: isFramed,
                      still: const TipTime(1),
                      text: 'What it does',
                      title: 'Pull',
                    ),
                  ],
                ),
                localizationsDelegates: sharedTextsDelegates,
              ),
            );
          }

          await pumpTip(isFramed: true);
          expect(find.byType(TipFrame), findsOneWidget);
          await pumpTip(isFramed: false);
          expect(find.byType(TipFrame), findsNothing);
          expect(find.text('The picture'), findsOneWidget);
        },
      );

      testWidgets(
        'an animation starts again at its end',
        (tester) async {
          await pump(tester);
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.text('Hold at 0.5'), findsOneWidget);
          await tester.pump(const Duration(seconds: 2));
          expect(find.text('Hold at 0.5'), findsOneWidget);
        },
      );

      testWidgets(
        'a swipe shows the next tip',
        (tester) async {
          await pump(tester);
          await tester.fling(
            find.byType(PageView),
            const Offset(-300, 0),
            1000,
          );
          for (var step = 0; step < 10; step++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
          expect(find.text('Hold'), findsNothing);
          expect(
            find.text('What Swipe does'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'without animations: the picture that shows the most',
        (tester) async {
          tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
            disableAnimations: true,
          );
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
          await pump(tester);
          await tester.pumpAndSettle();
          expect(find.text('Hold at 1.5'), findsOneWidget);
        },
      );

      testWidgets(
        'a screen reader gets the words, not the picture',
        (tester) async {
          await pump(tester);
          expect(
            find.bySemanticsLabel(RegExp('What Hold does')),
            findsOneWidget,
          );
          expect(
            find.bySemanticsLabel(RegExp('Hold at')),
            findsNothing,
          );
        },
      );
    },
  );
}
