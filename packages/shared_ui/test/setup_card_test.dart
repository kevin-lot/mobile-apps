import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/setup_card.dart';

void main() {
  testWidgets(
    'what is missing, and the button that sets it',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SetupCard(
              action: 'Allow access',
              icon: Icons.place_outlined,
              onAction: () => taps++,
              text: 'The app needs your location.',
            ),
          ),
        ),
      );
      expect(
        find.text('The app needs your location.'),
        findsOneWidget,
      );
      expect(
        find.byIcon(Icons.place_outlined),
        findsOneWidget,
      );
      await tester.tap(find.text('Allow access'));
      expect(taps, 1);
      // The card too.
      await tester.tap(find.text('The app needs your location.'));
      expect(taps, 2);
    },
  );

  testWidgets(
    'a narrow phone with a large text: the button under the text',
    (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(360, 915);
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      const text = 'Enter the key to see the rain on the map.';
      for (final (scale, under) in [(1.0, false), (2.0, true)]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SetupCard(
                action: 'Enter the key',
                icon: Icons.key,
                onAction: () {},
                text: text,
              ),
            ),
          ),
        );
        final words = tester.getRect(find.text(text));
        final button = tester.getRect(find.byType(TextButton));
        expect(
          button.top >= words.bottom,
          under,
          reason: 'text × $scale',
        );
        expect(tester.takeException(), isNull);
      }
    },
  );
}
