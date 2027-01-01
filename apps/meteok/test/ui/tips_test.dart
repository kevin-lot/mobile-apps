/// The tips of the settings.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/app_logo.dart';
import 'package:meteok/src/ui/places_screen.dart';
import 'package:meteok/src/ui/rain_view.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:meteok/src/ui/tips/tips_screen.dart';
import 'package:meteok/src/ui/view_buttons.dart';
import 'package:shared_testing/roboto.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/tip_parts.dart';

/// The words of each tip: a title can also be in its picture.
const _texts = [
  'Swipe to the side to change the view. Pull down to refresh.',
  'Touch and hold to move. Swipe to remove.',
];

void main() {
  setUpAll(loadRoboto);

  /// Not pumpAndSettle: the animations never end.
  Future<void> wait(
    WidgetTester tester, {
    required Duration time,
  }) async {
    const step = Duration(milliseconds: 100);
    for (var waited = Duration.zero; waited < time; waited += step) {
      await tester.pump(step);
    }
  }

  Future<void> next(WidgetTester tester) async {
    await tester.fling(
      find.byType(PageView),
      const Offset(-300, 0),
      1000,
    );
    await wait(tester, time: const Duration(seconds: 1));
  }

  // No ProviderScope: a tip that reads a forecast or a saved place fails.
  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const TipsScreen(),
        locale: locale,
        localizationsDelegates: meteokTextsDelegates,
        supportedLocales: MeteokTexts.supportedLocales,
        theme: appTheme(brightness: .dark, seed: AppLogo.color),
      ),
    );
  }

  testWidgets(
    'a swipe shows each tip, with its whole animation',
    (tester) async {
      await pump(tester);
      for (final text in _texts) {
        expect(find.text(text), findsOneWidget);
        // An overflow in one of its pictures fails the test.
        await wait(
          tester,
          time: const Duration(seconds: 11),
        );
        if (text != _texts.last) await next(tester);
      }
    },
  );

  testWidgets(
    'in French too, all the pictures fit',
    (tester) async {
      await pump(tester, locale: const Locale('fr'));
      for (final text in _texts) {
        await wait(
          tester,
          time: const Duration(seconds: 11),
        );
        if (text != _texts.last) await next(tester);
      }
      expect(
        find.text('Maintenez pour déplacer. Glissez pour supprimer.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the swipes go from the rain of now to the temperature, then a pull refreshes',
    (tester) async {
      await pump(tester);
      void expectView(
        ViewKind kind,
        RainView view,
      ) {
        expect(
          tester.widget<KindButtons>(find.byType(KindButtons)).selected,
          kind,
        );
        expect(
          tester.widget<ViewBar>(find.byType(ViewBar)).selected,
          view,
        );
      }

      expectView(.rain, .now);
      await wait(
        tester,
        time: const Duration(milliseconds: 1700),
      );
      expectView(.rain, .plus24);
      await wait(
        tester,
        time: const Duration(milliseconds: 1500),
      );
      expectView(.rain, .plus48);
      await wait(
        tester,
        time: const Duration(milliseconds: 1500),
      );
      expectView(.temperature, .now);
      expect(find.byType(TipRefresh), findsNothing);
      await wait(
        tester,
        time: const Duration(milliseconds: 2400),
      );
      expectView(.rain, .now);
      expect(find.byType(TipRefresh), findsOneWidget);
    },
  );

  testWidgets(
    'without animations: one picture, and nothing moves',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pump(tester);
      await next(tester);
      // Fails when something moves without end.
      await tester.pumpAndSettle();
      // A place is over the others: the moment that shows the most.
      expect(
        find.byType(SavedPlaceTile),
        findsNWidgets(3),
      );
    },
  );
}
