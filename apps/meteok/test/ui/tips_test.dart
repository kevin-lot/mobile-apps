/// The tips of the settings.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/app_logo.dart';
import 'package:meteok/src/ui/place_menu.dart';
import 'package:meteok/src/ui/rain_view.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:meteok/src/ui/tips/tips_screen.dart';
import 'package:meteok/src/ui/view_buttons.dart';
import 'package:shared_testing/roboto.dart';
import 'package:shared_ui/app_theme.dart';

const _titles = [
  'Change the view',
  'Refresh the weather',
  'See the weather of another place',
  'Arrange your places',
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
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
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

  testWidgets('a swipe shows each tip, with its whole animation', (tester) async {
    await pump(tester);
    for (final title in _titles) {
      expect(find.text(title), findsOneWidget);
      // An overflow in one of its pictures fails the test.
      await wait(tester, time: const Duration(seconds: 8));
      if (title != _titles.last) await next(tester);
    }
  });

  testWidgets('in French too, all the pictures fit', (tester) async {
    await pump(tester, locale: const Locale('fr'));
    for (final title in _titles) {
      await wait(tester, time: const Duration(seconds: 8));
      if (title != _titles.last) await next(tester);
    }
    expect(find.text('Ranger vos lieux'), findsOneWidget);
  });

  testWidgets('the swipes go from the rain of now to the temperature', (tester) async {
    await pump(tester);
    void expectView(
      ViewKind kind,
      RainView view,
    ) {
      expect(tester.widget<KindButtons>(find.byType(KindButtons)).selected, kind);
      expect(tester.widget<ViewBar>(find.byType(ViewBar)).selected, view);
    }

    expectView(.rain, .now);
    await wait(tester, time: const Duration(seconds: 2));
    expectView(.rain, .plus24);
    await wait(tester, time: const Duration(milliseconds: 1800));
    expectView(.rain, .plus48);
    await wait(tester, time: const Duration(milliseconds: 1800));
    expectView(.temperature, .now);
  });

  testWidgets('without animations: one picture, and nothing moves', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pump(tester);
    await next(tester);
    await next(tester);
    // Fails when something moves without end.
    await tester.pumpAndSettle();
    // The menu of the places is open: the moment that shows the most.
    expect(find.byType(PlaceTile), findsNWidgets(4));
  });
}
