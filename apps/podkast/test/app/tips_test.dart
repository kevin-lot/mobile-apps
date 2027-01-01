/// The tips of the settings.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/selection_bar.dart';
import 'package:podkast/src/ui/tips/tips_screen.dart';
import 'package:shared_testing/roboto.dart';

import '../support/app_harness.dart';

const _titles = [
  'Select episodes',
  'Select a range of episodes',
  'Arrange your podcasts',
  'Make a category',
  'Move a category',
  'Organize the queue',
  'Refresh the new episodes',
  'Delete downloads',
  'Read the name of a button',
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
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await wait(tester, time: const Duration(seconds: 1));
  }

  testWidgets('a swipe shows each tip, and its animation changes nothing', (tester) async {
    final app = await openTips(tester);
    for (final title in _titles) {
      expect(find.text(title), findsOneWidget);
      // An overflow in one of its pictures fails the test.
      await wait(tester, time: const Duration(seconds: 9));
      if (title != _titles.last) await next(tester);
    }
    expect(app.playback.calls, isEmpty);
    expect(app.playback.upNext.value, isEmpty);
    expect(app.subscriptions.podcasts, isEmpty);
  });

  testWidgets('a tap on the picture does nothing', (tester) async {
    final app = await openTips(tester);
    await tester.tapAt(tester.getCenter(find.byType(TipsScreen)));
    await tester.pump();
    expect(app.playback.calls, isEmpty);
  });

  testWidgets('on a phone on its side with large letters: all the tips fit', (tester) async {
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openTips(tester);
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pump();
    for (final title in _titles) {
      expect(find.text(title), findsOneWidget);
      if (title != _titles.last) await next(tester);
    }
  });

  testWidgets('on a small screen with large letters: the end of each text can be read', (tester) async {
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openTips(tester);
    tester.view.physicalSize = const Size(960, 1440);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pump();
    final bottom = tester.getBottomLeft(find.byType(PageView)).dy;
    for (final title in _titles) {
      final words = find.ancestor(matching: find.byType(Column), of: find.text(title)).first;
      await tester.drag(find.text(title), const Offset(0, -900));
      await wait(tester, time: const Duration(seconds: 1));
      expect(tester.getBottomLeft(words).dy, lessThanOrEqualTo(bottom));
      if (title != _titles.last) await next(tester);
    }
  });

  testWidgets('without animations: one picture, and nothing moves', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await openTips(tester);
    // The moment that shows the most.
    expect(
      find.descendant(
        matching: find.text('3 selected'),
        of: find.byType(SelectionBar),
      ),
      findsOneWidget,
    );
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
