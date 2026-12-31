import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/blinking_target.dart';

void main() {
  const key = ValueKey('target');

  Future<void> open(
    WidgetTester tester, {
    bool reduceMotion = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
          child: child ?? const SizedBox(),
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                for (var i = 0; i < 30; i++) ListTile(title: Text('Line $i')),
                const BlinkingTarget(
                  child: ListTile(
                    key: key,
                    title: Text('Folder'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double alpha(WidgetTester tester) {
    return tester
            .widget<Material>(
              find
                  .ancestor(
                    matching: find.byType(Material),
                    of: find.byKey(key),
                  )
                  .first,
            )
            .color
            ?.a ??
        fail('The line has a color');
  }

  testWidgets(
    'the page scrolls to it, and it blinks three times',
    (
      tester,
    ) async {
      await open(tester);
      expect(alpha(tester), 0);
      var blinks = 0;
      var lit = false;
      for (var time = 0; time < 3200; time += 20) {
        await tester.pump(const Duration(milliseconds: 20));
        final now = alpha(tester) > 0.5;
        if (now && !lit) blinks++;
        lit = now;
      }
      expect(blinks, 3);
      expect(alpha(tester), moreOrLessEquals(0));
      expect(
        find.byKey(key).hitTestable(),
        findsOneWidget,
      );
      // Nothing moves after that.
      expect(await tester.pumpAndSettle(), 1);
    },
  );

  testWidgets(
    'with no animations, it stays lit, then goes out',
    (
      tester,
    ) async {
      await open(tester, reduceMotion: true);
      await tester.pump();
      expect(
        find.byKey(key).hitTestable(),
        findsOneWidget,
      );
      for (var i = 0; i < 4; i++) {
        expect(alpha(tester), 1);
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pump(const Duration(milliseconds: 1500));
      expect(alpha(tester), 0);
    },
  );
}
