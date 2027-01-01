/// The tips of the settings.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/selection_bar.dart';
import 'package:podkast/src/ui/tips/tips_screen.dart';
import 'package:shared_testing/roboto.dart';

import '../support/app_harness.dart';

/// The words of each tip: a title can also be in its picture.
const _texts = [
  'Touch and hold a podcast, or the name of a category, then drag it.',
  'Pull down to refresh.',
  'Touch and hold to select, then further down for the full range.',
  'Touch and hold to select. Swipe to delete.',
  'Touch and hold to move. Swipe to remove.',
  'Touch and hold a button to read its name.',
];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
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

  Future<TestApp> openTips(WidgetTester tester) async {
    final app = await pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tips'));
    await wait(tester, time: const Duration(seconds: 1));
    return app;
  }

  Future<void> next(WidgetTester tester) async {
    await tester.fling(
      find.byType(PageView),
      const Offset(-300, 0),
      1000,
    );
    await wait(tester, time: const Duration(seconds: 1));
  }

  testWidgets(
    'a swipe shows each tip, and its animation changes nothing',
    (tester) async {
      final app = await openTips(tester);
      for (final text in _texts) {
        expect(find.text(text), findsOneWidget);
        // An overflow in one of its pictures fails the test.
        await wait(
          tester,
          time: const Duration(seconds: 12),
        );
        if (text != _texts.last) await next(tester);
      }
      expect(app.playback.calls, isEmpty);
      expect(app.playback.upNext.value, isEmpty);
      expect(app.subscriptions.podcasts, isEmpty);
    },
  );

  testWidgets(
    'a tap on the picture does nothing',
    (tester) async {
      final app = await openTips(tester);
      await tester.tapAt(tester.getCenter(find.byType(TipsScreen)));
      await tester.pump();
      expect(app.playback.calls, isEmpty);
    },
  );

  testWidgets(
    'on a phone on its side with large letters: all the tips fit',
    (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openTips(tester);
      tester.view.physicalSize = const Size(2400, 1080);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pump();
      for (final text in _texts) {
        expect(find.text(text), findsOneWidget);
        if (text != _texts.last) await next(tester);
      }
    },
  );

  testWidgets(
    'on a small screen with large letters: the end of each text can be read',
    (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openTips(tester);
      tester.view.physicalSize = const Size(960, 1440);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pump();
      final bottom = tester.getBottomLeft(find.byType(PageView)).dy;
      for (final text in _texts) {
        final words = find
            .ancestor(
              matching: find.byType(Column),
              of: find.text(text),
            )
            .first;
        await tester.drag(
          find.byType(PageView),
          const Offset(0, -900),
        );
        await wait(tester, time: const Duration(seconds: 1));
        expect(
          tester.getBottomLeft(words).dy,
          lessThanOrEqualTo(bottom),
        );
        if (text != _texts.last) await next(tester);
      }
    },
  );

  testWidgets(
    'Storage: a long press, a tap, a second long press, the bin, "Undo", then a swipe',
    (tester) async {
      await openTips(tester);
      for (var tip = 0; tip < 3; tip++) {
        await next(tester);
      }
      // The bar, then the messages, in the order of the animation.
      const steps = ['1 selected', '2 selected', '4 selected', '4 episodes deleted', '1 episode deleted'];
      final seen = <String>[];
      for (var tick = 0; tick < 120; tick++) {
        await tester.pump(const Duration(milliseconds: 100));
        for (final words in steps) {
          final shown = find.text(words).evaluate().isNotEmpty;
          if (shown && !seen.contains(words)) seen.add(words);
        }
      }
      expect(seen, steps);
    },
  );

  testWidgets(
    'without animations: one picture for each tip, and nothing moves',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await openTips(tester);
      await next(tester);
      await next(tester);
      await tester.pumpAndSettle();
      // The moment that shows the most.
      expect(
        find.descendant(
          matching: find.text('4 selected'),
          of: find.byType(SelectionBar),
        ),
        findsOneWidget,
      );
      expect(
        tester.binding.hasScheduledFrame,
        isFalse,
      );
    },
  );
}
