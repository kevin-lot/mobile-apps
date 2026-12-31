import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/spinning_refresh.dart';
import 'package:shared_ui/texts.dart';

void main() {
  const mark = ColoredBox(
    color: Colors.teal,
    key: ValueKey('mark'),
  );

  Future<Completer<void>> pumpList(
    WidgetTester tester, {
    bool canPull = true,
    Color? color,
    bool reduceMotion = false,
    bool refreshing = false,
  }) async {
    final refreshed = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
          child: child ?? const SizedBox(),
        ),
        home: Scaffold(
          body: SpinningRefresh(
            color: color,
            mark: mark,
            onRefresh: canPull ? () => refreshed.future : null,
            refreshing: refreshing,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                for (var i = 0; i < 30; i++) SizedBox(height: 40, child: Text('Item $i')),
              ],
            ),
          ),
        ),
        localizationsDelegates: sharedTextsDelegates,
      ),
    );
    return refreshed;
  }

  double turnOf(WidgetTester tester) {
    return tester
        .widget<Transform>(
          find
              .ancestor(
                matching: find.byType(Transform),
                of: find.byKey(const ValueKey('mark')),
              )
              .first,
        )
        .transform
        .getRotation()
        .entry(1, 0);
  }

  testWidgets(
    'the mark comes with the pull, spins, then goes',
    (tester) async {
      final refreshing = await pumpList(tester);
      expect(
        find.byKey(const ValueKey('mark')),
        findsNothing,
      );

      await tester.fling(
        find.text('Item 0'),
        const Offset(0, 300),
        1000,
      );
      // Frame by frame: the indicator snaps back, then refreshes.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(
        find.byKey(const ValueKey('mark')),
        findsOneWidget,
      );

      // It spins while the refresh runs.
      final before = turnOf(tester);
      await tester.pump(const Duration(milliseconds: 250));
      expect(turnOf(tester), isNot(before));

      refreshing.complete();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('mark')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'a pull in a scroll view of the page refreshes too',
    (
      tester,
    ) async {
      var refreshes = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: SpinningRefresh(
            mark: const SizedBox.shrink(),
            onRefresh: () async => refreshes++,
            child: SingleChildScrollView(
              primary: false,
              child: SizedBox(
                height: 600,
                child: ListView(
                  primary: false,
                  children: [
                    for (var i = 0; i < 30; i++) SizedBox(height: 50, child: Text('Row $i')),
                  ],
                ),
              ),
            ),
          ),
          localizationsDelegates: sharedTextsDelegates,
        ),
      );
      await tester.fling(
        find.text('Row 1'),
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();
      expect(refreshes, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a pull does not turn the mark, the refresh does',
    (
      tester,
    ) async {
      final refreshed = await pumpList(tester);
      final finger = await tester.startGesture(tester.getCenter(find.text('Item 0')));
      final mark = find.byKey(const ValueKey('mark'));
      var last = double.negativeInfinity;
      for (var i = 0; i < 4; i++) {
        await finger.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.getCenter(mark).dy,
          greaterThan(last),
        );
        last = tester.getCenter(mark).dy;
        expect(turnOf(tester), 0);
      }
      // Past the point where a release refreshes: still no turn.
      await finger.moveBy(const Offset(0, 200));
      await tester.pump(const Duration(milliseconds: 100));
      expect(turnOf(tester), 0);

      await finger.up();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(turnOf(tester), isNot(0));
      refreshed.complete();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'without animations, the mark comes but does not turn',
    (
      tester,
    ) async {
      await pumpList(tester, reduceMotion: true);
      final finger = await tester.startGesture(tester.getCenter(find.text('Item 0')));
      for (var i = 0; i < 4; i++) {
        await finger.moveBy(const Offset(0, 30));
        await tester.pump();
      }
      // Pulled, but not turned with the finger.
      expect(
        find.byKey(const ValueKey('mark')),
        findsOneWidget,
      );
      expect(turnOf(tester), 0);

      await finger.moveBy(const Offset(0, 200));
      await finger.up();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // The refresh runs: the mark is there, and nothing spins.
      expect(
        find.byKey(const ValueKey('mark')),
        findsOneWidget,
      );
      expect(turnOf(tester), 0);
      expect(tester.hasRunningAnimations, isFalse);
    },
  );

  /// No frame shows the mark. It must be built at least once, off stage:
  /// if not, the indicator started no pull, and nothing was tested.
  Future<void> expectNoMarkWhile(
    WidgetTester tester,
    Future<void> Function() scroll,
  ) async {
    final shown = find.byKey(const ValueKey('mark'));
    final built = find.byKey(
      const ValueKey('mark'),
      skipOffstage: false,
    );
    var wasBuilt = false;
    Future<void> frame() async {
      expect(shown, findsNothing);
      wasBuilt |= built.evaluate().isNotEmpty;
    }

    await scroll();
    await frame();
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await frame();
    }
    expect(wasBuilt, isTrue);
  }

  // From the top, the indicator starts a pull, then cancels it.
  testWidgets(
    'a scroll down from the top shows no mark',
    (tester) async {
      await pumpList(tester);
      await expectNoMarkWhile(
        tester,
        () async {
          final finger = await tester.startGesture(tester.getCenter(find.text('Item 5')));
          for (var i = 0; i < 10; i++) {
            await finger.moveBy(const Offset(0, -30));
            await tester.pump();
            expect(
              find.byKey(const ValueKey('mark')),
              findsNothing,
            );
          }
          await finger.up();
        },
      );
    },
  );

  // The cancel comes when the list stops, at its bottom.
  testWidgets(
    'a fling down from the top shows no mark',
    (tester) async {
      await pumpList(tester);
      await expectNoMarkWhile(
        tester,
        () => tester.fling(
          find.text('Item 5'),
          const Offset(0, -2000),
          3000,
        ),
      );
      expect(find.text('Item 29'), findsOneWidget);
    },
  );

  testWidgets(
    'the circle under the mark takes the given color',
    (
      tester,
    ) async {
      await pumpList(tester, color: Colors.purple);
      await tester.fling(
        find.text('Item 0'),
        const Offset(0, 300),
        1000,
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      final circle = tester.widget<Material>(
        find
            .ancestor(
              matching: find.byType(Material),
              of: find.byKey(const ValueKey('mark')),
            )
            .first,
      );
      expect(circle.color, Colors.purple);
    },
  );

  final shownMark = find.byKey(const ValueKey('mark'));

  testWidgets(
    'a refresh with no pull: the mark comes down, spins, then goes',
    (
      tester,
    ) async {
      await pumpList(tester, refreshing: true);
      await tester.pump(const Duration(milliseconds: 100));
      final top = tester.getCenter(shownMark).dy;
      await tester.pump(const Duration(milliseconds: 300));
      final rest = tester.getCenter(shownMark).dy;
      expect(rest, greaterThan(top));
      expect(
        rest,
        moreOrLessEquals(SpinningRefresh.restsAt + SpinningRefresh.size / 2),
      );
      expect(
        find.bySemanticsLabel('Updating'),
        findsOneWidget,
      );
      final before = turnOf(tester);
      await tester.pump(const Duration(milliseconds: 250));
      expect(turnOf(tester), isNot(before));

      await pumpList(tester);
      await tester.pumpAndSettle();
      expect(shownMark, findsNothing);
    },
  );

  testWidgets(
    'a short wait: the mark goes back up, and does not flash',
    (
      tester,
    ) async {
      await pumpList(tester, refreshing: true);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      await pumpList(tester);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (shownMark.evaluate().isEmpty) continue;
        expect(
          tester.getBottomLeft(shownMark).dy,
          lessThan(SpinningRefresh.size / 4),
        );
      }
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey('mark'),
          skipOffstage: false,
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'a short wait during a scroll does not flash',
    (tester) async {
      await pumpList(tester);
      final finger = await tester.startGesture(tester.getCenter(find.text('Item 5')));
      for (var i = 0; i < 3; i++) {
        await finger.moveBy(const Offset(0, -10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await pumpList(tester, refreshing: true);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      await pumpList(tester);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (shownMark.evaluate().isEmpty) continue;
        expect(
          tester.getBottomLeft(shownMark).dy,
          lessThan(SpinningRefresh.size / 4),
        );
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(shownMark, findsNothing);
    },
  );

  testWidgets(
    'with no onRefresh, a pull shows nothing, a wait still does',
    (
      tester,
    ) async {
      await pumpList(tester, canPull: false);
      await tester.fling(
        find.text('Item 0'),
        const Offset(0, 300),
        1000,
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(shownMark, findsNothing);
      }

      await pumpList(tester, canPull: false, refreshing: true);
      await tester.pump(const Duration(milliseconds: 400));
      expect(shownMark, findsOneWidget);
      await pumpList(tester, canPull: false);
      await tester.pumpAndSettle();
      expect(shownMark, findsNothing);
    },
  );

  testWidgets(
    'a pull that starts a refresh: one mark, that stays at its place',
    (tester) async {
      final refreshed = await pumpList(tester);
      await tester.fling(
        find.text('Item 0'),
        const Offset(0, 300),
        1000,
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final rest = tester.getCenter(shownMark).dy;
      await pumpList(tester, refreshing: true);
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        tester.getCenter(shownMark).dy,
        moreOrLessEquals(rest),
      );

      // The pull ends first: the refresh keeps the mark.
      refreshed.complete();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.getCenter(shownMark).dy,
          moreOrLessEquals(rest),
        );
      }
      await pumpList(tester);
      await tester.pumpAndSettle();
      expect(shownMark, findsNothing);
    },
  );

  testWidgets(
    'a scroll during a refresh does not move the mark',
    (
      tester,
    ) async {
      await pumpList(tester, refreshing: true);
      await tester.pump(const Duration(milliseconds: 400));
      final rest = tester.getCenter(shownMark).dy;
      final finger = await tester.startGesture(tester.getCenter(find.text('Item 5')));
      for (final move in [10.0, 20.0, -30.0, -60.0]) {
        await finger.moveBy(Offset(0, move));
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          tester.getCenter(shownMark).dy,
          moreOrLessEquals(rest),
        );
      }
      await finger.up();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        tester.getCenter(shownMark).dy,
        moreOrLessEquals(rest),
      );
      await pumpList(tester);
      await tester.pumpAndSettle();
      expect(shownMark, findsNothing);
    },
  );

  testWidgets(
    'a refresh that ends during a pull gives the mark to the finger',
    (tester) async {
      await pumpList(tester, refreshing: true);
      await tester.pump(const Duration(milliseconds: 400));
      final finger = await tester.startGesture(tester.getCenter(find.text('Item 5')));
      for (var i = 0; i < 4; i++) {
        await finger.moveBy(const Offset(0, 20));
        await tester.pump();
      }
      await pumpList(tester);
      await tester.pump(const Duration(milliseconds: 400));
      final pulled = tester.getCenter(shownMark).dy;
      // The refresh left it at any angle: the finger holds it upright.
      expect(turnOf(tester), 0);
      await finger.moveBy(const Offset(0, 10));
      await tester.pump();
      expect(
        tester.getCenter(shownMark).dy,
        greaterThan(pulled),
      );
      await finger.moveBy(const Offset(0, -10));
      await tester.pump();
      expect(
        tester.getCenter(shownMark).dy,
        moreOrLessEquals(pulled),
      );
      await finger.up();
      await tester.pumpAndSettle();
      expect(shownMark, findsNothing);
    },
  );

  testWidgets(
    'a refresh that ends during a scroll: the mark fades in place',
    (
      tester,
    ) async {
      await pumpList(tester, refreshing: true);
      await tester.pump(const Duration(milliseconds: 400));
      final rest = tester.getCenter(shownMark).dy;
      final finger = await tester.startGesture(tester.getCenter(find.text('Item 5')));
      for (var i = 0; i < 4; i++) {
        await finger.moveBy(const Offset(0, -20));
        await tester.pump();
      }
      await pumpList(tester);
      await tester.pump(const Duration(milliseconds: 50));
      // The release cancels the pull that the indicator started.
      await finger.up();
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        tester.getCenter(shownMark).dy,
        moreOrLessEquals(rest),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey('mark'),
          skipOffstage: false,
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'the mark goes back up with the finger',
    (tester) async {
      await pumpList(tester);
      final finger = await tester.startGesture(tester.getCenter(find.text('Item 5')));
      for (var i = 0; i < 9; i++) {
        await finger.moveBy(const Offset(0, 20));
        await tester.pump();
      }
      var last = tester.getCenter(shownMark).dy;
      // No more armed on the way: the mark does not jump.
      for (var i = 0; i < 6; i++) {
        await finger.moveBy(const Offset(0, -20));
        await tester.pump();
        final y = tester.getCenter(shownMark).dy;
        expect(last - y, inInclusiveRange(-0.01, 13));
        last = y;
      }
      expect(last, lessThan(SpinningRefresh.restsAt));
      await finger.up();
      await tester.pumpAndSettle();
      expect(shownMark, findsNothing);
    },
  );

  testWidgets(
    'without animations, a refresh with no pull shows a still mark',
    (
      tester,
    ) async {
      await pumpList(
        tester,
        reduceMotion: true,
        refreshing: true,
      );
      expect(
        tester.getCenter(shownMark).dy,
        SpinningRefresh.restsAt + SpinningRefresh.size / 2,
      );
      expect(tester.hasRunningAnimations, isFalse);
      await pumpList(tester, reduceMotion: true);
      expect(tester.takeException(), isNull);
      expect(shownMark, findsNothing);
    },
  );

  // Nothing fades: the mark goes in the same frame, with no error.
  testWidgets(
    'without animations, the mark goes when the refresh ends',
    (
      tester,
    ) async {
      final refreshing = await pumpList(tester, reduceMotion: true);
      await tester.fling(
        find.text('Item 0'),
        const Offset(0, 300),
        1000,
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(
        find.byKey(const ValueKey('mark')),
        findsOneWidget,
      );

      refreshing.complete();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('mark')),
        findsNothing,
      );
    },
  );
}
