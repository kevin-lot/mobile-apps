import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/ui/motion.dart';

void main() {
  /// The icon's rotation (sine of its angle): negative is counter-clockwise.
  double angleOf(WidgetTester tester) {
    return tester
        .widgetList<Transform>(
          find.descendant(
            matching: find.byType(Transform),
            of: find.byType(NudgeIconButton),
          ),
        )
        .map((t) => t.transform.entry(1, 0))
        .fold(0.0, (a, b) => b.abs() > a.abs() ? b : a);
  }

  Widget nudge(
    VoidCallback onPressed, {
    bool reduceMotion = false,
  }) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Center(
          child: NudgeIconButton(
            direction: AxisDirection.left,
            icon: Icons.replay_10,
            onPressed: onPressed,
            tooltip: 'Back',
          ),
        ),
      ),
    );
  }

  group(
    'animationsOff',
    () {
      Future<bool> offWith(
        WidgetTester tester, {
        required bool disabled,
      }) async {
        late bool off;
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(disableAnimations: disabled),
            child: Builder(
              builder: (context) {
                off = animationsOff(context);
                return const SizedBox();
              },
            ),
          ),
        );
        return off;
      }

      testWidgets(
        'follows the system setting',
        (tester) async {
          expect(
            await offWith(tester, disabled: true),
            isTrue,
          );
          expect(
            await offWith(tester, disabled: false),
            isFalse,
          );
        },
      );
    },
  );

  testWidgets(
    'the ±10 s icon turns back and returns, and acts at once',
    (
      tester,
    ) async {
      var pressed = 0;
      await tester.pumpWidget(nudge(() => pressed++));
      expect(angleOf(tester), 0);

      await tester.tap(find.byTooltip('Back'));
      expect(pressed, 1);
      await tester.pump(); // Starts the animation clock.
      await tester.pump(const Duration(milliseconds: 120));
      // Counter-clockwise for "back".
      expect(angleOf(tester), lessThan(0));

      await tester.pumpAndSettle();
      expect(angleOf(tester), closeTo(0, 1e-9));
    },
  );

  testWidgets(
    'no nudge with animations turned off',
    (tester) async {
      await tester.pumpWidget(nudge(() {}, reduceMotion: true));
      await tester.tap(find.byTooltip('Back'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(angleOf(tester), closeTo(0, 1e-9));
    },
  );

  testWidgets(
    'play and pause swap with a short transition',
    (tester) async {
      Widget icon(IconData data) {
        return MaterialApp(home: Center(child: SwapIcon(data)));
      }

      await tester.pumpWidget(icon(Icons.play_arrow));
      await tester.pumpWidget(icon(Icons.pause));
      await tester.pump(const Duration(milliseconds: 50));
      // Both during the swap, the new one only afterwards.
      expect(
        find.byIcon(Icons.play_arrow),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.pause), findsOneWidget);
      await tester.pumpAndSettle();
      expect(
        find.byIcon(Icons.play_arrow),
        findsNothing,
      );
      expect(find.byIcon(Icons.pause), findsOneWidget);
    },
  );

  group(
    'ArtworkHero',
    () {
      final feed = Uri.parse('https://example.com/feed.xml');

      /// A small artwork that opens a page with a large one.
      Widget app({bool reduceMotion = false}) {
        return MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
            child: child ?? const SizedBox(),
          ),
          home: Builder(
            builder: (context) => Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Align(
                      alignment: Alignment.topLeft,
                      child: ArtworkHero(
                        feedUrl: FeedUrl(feed),
                        child: const SizedBox.square(dimension: 200, key: Key('large')),
                      ),
                    ),
                  ),
                ),
                child: ArtworkHero(
                  feedUrl: FeedUrl(feed),
                  child: const SizedBox.square(dimension: 50, key: Key('small')),
                ),
              ),
            ),
          ),
        );
      }

      testWidgets(
        'the artwork grows from the tile to the page',
        (tester) async {
          await tester.pumpWidget(app());
          await tester.tap(find.byKey(const Key('small')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 150));

          // In flight: between the two sizes.
          final size = tester.getSize(find.byKey(const Key('large')));
          expect(size.width, greaterThan(50));
          expect(size.width, lessThan(200));

          await tester.pumpAndSettle();
          expect(
            tester.getSize(find.byKey(const Key('large'))).width,
            200,
          );
        },
      );

      testWidgets(
        'no flight with animations turned off',
        (tester) async {
          await tester.pumpWidget(app(reduceMotion: true));
          expect(find.byType(Hero), findsNothing);
        },
      );
    },
  );

  group(
    'FliesWhenVisible',
    () {
      final feed = Uri.parse('https://example.com/feed.xml');
      const small = Key('small');

      /// Opens the page, scrolls it by [scrolled], and goes back: the place of
      /// the small artwork during the transition.
      Future<Rect> flightAfter(
        WidgetTester tester,
        double scrolled,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Center(
                child: GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ListView(
                        children: [
                          SizedBox(
                            height: 2000,
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: FliesWhenVisible(
                                child: ArtworkHero(
                                  feedUrl: FeedUrl(feed),
                                  child: const SizedBox.square(dimension: 200),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  child: ArtworkHero(
                    feedUrl: FeedUrl(feed),
                    child: const ColoredBox(
                      color: Colors.red,
                      key: small,
                      child: SizedBox.square(dimension: 50),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final home = tester.getRect(find.byKey(small));
        await tester.tap(find.byKey(small));
        await tester.pumpAndSettle();
        final list = find.byType(Scrollable);
        tester.state<ScrollableState>(list).position.jumpTo(scrolled);
        await tester.pump();

        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        final during = tester.getRect(find.byKey(small));
        await tester.pumpAndSettle();
        expect(tester.getRect(find.byKey(small)), home);
        return during;
      }

      testWidgets(
        'partly on the screen: it flies back',
        (tester) async {
          final rect = await flightAfter(tester, 150);
          expect(rect.width, greaterThan(50));
        },
      );

      testWidgets(
        'above the screen: it is in its place at once',
        (tester) async {
          final rect = await flightAfter(tester, 800);
          expect(rect.size, const Size.square(50));
        },
      );

      testWidgets(
        'scrolled back to it: it flies again',
        (tester) async {
          final rect = await flightAfter(tester, 0);
          expect(rect.width, greaterThan(50));
        },
      );
    },
  );

  group(
    'Entrance',
    () {
      /// The opacity of item [index].
      double opacityOf(
        WidgetTester tester,
        int index,
      ) {
        return tester
            .widget<FadeTransition>(
              find
                  .descendant(
                    matching: find.byType(FadeTransition),
                    of: find.byKey(ValueKey(index)),
                  )
                  .first,
            )
            .opacity
            .value;
      }

      Widget list(
        int count, {
        bool reduceMotion = false,
        Random? shuffle,
      }) {
        return MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: EntranceStagger(
              shuffle: shuffle,
              child: ListView(
                children: [
                  for (var i = 0; i < count; i++)
                    Entrance(
                      index: i,
                      key: ValueKey(i),
                      child: SizedBox(height: 40, child: Text('Item $i')),
                    ),
                ],
              ),
            ),
          ),
        );
      }

      testWidgets(
        'the items come in one after the other',
        (tester) async {
          await tester.pumpWidget(list(3));
          await tester.pump();
          await tester.pump(Entrance.step);
          await tester.pump(Entrance.step);
          // The first is on its way, the third has not started.
          expect(opacityOf(tester, 0), greaterThan(0));
          expect(opacityOf(tester, 2), 0);

          await tester.pumpAndSettle();
          for (var i = 0; i < 3; i++) {
            expect(opacityOf(tester, i), 1);
          }
        },
      );

      testWidgets(
        'shuffled: the items come in a random order',
        (tester) async {
          // The same draws as the stagger: one per item, in their order.
          final draws = Random(7);
          final steps = [
            for (var i = 0; i < 11; i++) draws.nextInt(Entrance.maxSteps + 1),
          ];
          // Not their order: a later item comes before an earlier one.
          expect(
            [
              for (var i = 1; i < 11; i++) steps[i] < steps[i - 1],
            ],
            contains(true),
          );

          await tester.pumpWidget(list(11, shuffle: Random(7)));
          const half = Entrance.maxSteps ~/ 2;
          await tester.pump(Entrance.step * half + const Duration(milliseconds: 1));
          await tester.pump(const Duration(milliseconds: 16));
          for (var i = 0; i < 11; i++) {
            expect(
              opacityOf(tester, i) > 0,
              steps[i] <= half,
              reason: 'item $i waits ${steps[i]} steps',
            );
          }

          await tester.pumpAndSettle();
          for (var i = 0; i < 11; i++) {
            expect(opacityOf(tester, i), 1);
          }
        },
      );

      testWidgets(
        'an item added after the window shows at once',
        (tester) async {
          await tester.pumpWidget(list(2));
          await tester.pumpAndSettle();
          await tester.pump(EntranceStagger.window);

          await tester.pumpWidget(list(3));
          expect(opacityOf(tester, 2), 1);
        },
      );

      testWidgets(
        'an item reached by a scroll shows at once',
        (tester) async {
          await tester.pumpWidget(list(200));
          tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(2000);
          await tester.pump();
          // In the window, where the items at the top still wait.
          expect(opacityOf(tester, 55), 1);
        },
      );

      /// The app goes to the background, then comes back.
      Future<void> backAndForth(WidgetTester tester) async {
        // One state after the other, as the platform sends them.
        for (final state in const [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        await tester.pump();
      }

      testWidgets(
        'not again when the app comes back',
        (tester) async {
          await tester.pumpWidget(list(3));
          await tester.pumpAndSettle();
          await tester.pump(EntranceStagger.window);

          await backAndForth(tester);
          expect(opacityOf(tester, 2), 1);
        },
      );

      testWidgets(
        'without animations, all show at once',
        (tester) async {
          await tester.pumpWidget(list(3, reduceMotion: true));
          for (var i = 0; i < 3; i++) {
            expect(opacityOf(tester, i), 1);
          }
        },
      );
    },
  );

  group(
    'Squish',
    () {
      Widget squish({bool reduceMotion = false}) {
        return MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: const Center(child: Squish(child: Icon(Icons.speed))),
          ),
        );
      }

      double scaleOf(WidgetTester tester) {
        return tester
            .widget<Transform>(
              find.descendant(
                matching: find.byType(Transform),
                of: find.byType(Squish),
              ),
            )
            .transform
            // The x scale: the matrix keeps z at 1.
            .storage[0];
      }

      testWidgets(
        'sinks under the finger, then bounces past its size',
        (
          tester,
        ) async {
          await tester.pumpWidget(squish());
          final finger = await tester.startGesture(tester.getCenter(find.byIcon(Icons.speed)));
          // It waits as a tap does before it sinks.
          await tester.pump();
          expect(scaleOf(tester), 1);
          await tester.pump(kPressTimeout);
          await tester.pumpAndSettle();
          expect(
            scaleOf(tester),
            closeTo(Squish.pressed, 0.001),
          );

          await finger.up();
          var largest = 0.0;
          for (var i = 0; i < 20; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            if (scaleOf(tester) > largest) largest = scaleOf(tester);
          }
          expect(largest, greaterThan(1));
          await tester.pumpAndSettle();
          expect(scaleOf(tester), closeTo(1, 0.001));
        },
      );

      testWidgets(
        'a quick tap sinks it, then it bounces back',
        (tester) async {
          await tester.pumpWidget(squish());
          await tester.tap(find.byIcon(Icons.speed));
          var smallest = 1.0;
          for (var i = 0; i < 20; i++) {
            await tester.pump(const Duration(milliseconds: 16));
            if (scaleOf(tester) < smallest) smallest = scaleOf(tester);
          }
          expect(smallest, lessThan(0.95));
          await tester.pumpAndSettle();
          expect(scaleOf(tester), closeTo(1, 0.001));
        },
      );

      testWidgets(
        'a drag that starts on it does not sink it',
        (tester) async {
          await tester.pumpWidget(squish());
          final finger = await tester.startGesture(tester.getCenter(find.byIcon(Icons.speed)));
          await finger.moveBy(const Offset(0, 40));
          await tester.pump(kPressTimeout);
          await tester.pumpAndSettle();
          expect(scaleOf(tester), closeTo(1, 0.001));
          await finger.up();
          await tester.pumpAndSettle();
          expect(scaleOf(tester), closeTo(1, 0.001));
        },
      );

      testWidgets(
        'without animations, it stays',
        (tester) async {
          await tester.pumpWidget(squish(reduceMotion: true));
          await tester.startGesture(tester.getCenter(find.byIcon(Icons.speed)));
          await tester.pump();
          expect(scaleOf(tester), 1);
          // Also after the wait of a tap.
          await tester.pump(kPressTimeout);
          await tester.pumpAndSettle();
          expect(scaleOf(tester), 1);
        },
      );
    },
  );

  group(
    'Looping',
    () {
      Widget looping({
        required bool running,
        bool reduceMotion = false,
      }) {
        return MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: Looping(
              builder: (context, time) => Text(time.value.toStringAsFixed(1)),
              from: 0.2,
              period: const Duration(seconds: 1),
              running: running,
            ),
          ),
        );
      }

      testWidgets(
        'rests where it starts, loops while running, then stays',
        (
          tester,
        ) async {
          await tester.pumpWidget(looping(running: false));
          expect(find.text('0.2'), findsOneWidget);
          expect(tester.hasRunningAnimations, isFalse);

          await tester.pumpWidget(looping(running: true));
          expect(tester.hasRunningAnimations, isTrue);

          await tester.pumpWidget(looping(running: false));
          expect(tester.hasRunningAnimations, isFalse);
        },
      );

      testWidgets(
        'a new period applies while it runs',
        (tester) async {
          late Animation<double> time;
          Widget host(int milliseconds) {
            return Looping(
              builder: (context, t) {
                time = t;
                return const SizedBox();
              },
              period: Duration(milliseconds: milliseconds),
              running: true,
            );
          }

          await tester.pumpWidget(host(1000));
          await tester.pump(const Duration(milliseconds: 100));

          await tester.pumpWidget(host(2000));
          final before = time.value;
          await tester.pump(const Duration(milliseconds: 200));
          // A tenth of the new period, not a fifth of the old one.
          expect(time.value - before, closeTo(0.1, 0.01));
        },
      );

      testWidgets(
        'without animations, it does not run',
        (tester) async {
          await tester.pumpWidget(
            looping(
              reduceMotion: true,
              running: true,
            ),
          );
          expect(tester.hasRunningAnimations, isFalse);
        },
      );
    },
  );

  group(
    'SwitchingAppBar',
    () {
      Widget page(
        String title, {
        bool reduceMotion = false,
      }) {
        return MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: Scaffold(
              appBar: SwitchingAppBar(
                child: AppBar(
                  key: ValueKey(title),
                  title: Text(title),
                ),
              ),
            ),
          ),
        );
      }

      testWidgets(
        'the new bar fades in over the old one',
        (tester) async {
          await tester.pumpWidget(page('Podcast'));
          await tester.pumpWidget(page('1 selected'));
          await tester.pump(SwitchingAppBar.duration ~/ 2);
          expect(find.text('Podcast'), findsOneWidget);
          expect(find.text('1 selected'), findsOneWidget);

          await tester.pumpAndSettle();
          expect(find.text('Podcast'), findsNothing);
        },
      );

      testWidgets(
        'without animations, it swaps at once',
        (tester) async {
          await tester.pumpWidget(page('Podcast', reduceMotion: true));
          await tester.pumpWidget(page('1 selected', reduceMotion: true));
          await tester.pump();
          expect(find.text('Podcast'), findsNothing);
          expect(find.text('1 selected'), findsOneWidget);
        },
      );
    },
  );

  group(
    'PopIn',
    () {
      double scaleOf(WidgetTester tester) {
        return tester
            .widget<Transform>(
              find
                  .ancestor(
                    matching: find.byType(Transform),
                    of: find.byIcon(Icons.check_circle),
                  )
                  .first,
            )
            .transform
            .entry(0, 0);
      }

      Widget popIn({bool reduceMotion = false}) {
        return MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: const Center(
              child: PopIn(
                child: Icon(Icons.check_circle),
              ),
            ),
          ),
        );
      }

      testWidgets(
        'grows in when it first shows',
        (tester) async {
          await tester.pumpWidget(popIn());
          expect(scaleOf(tester), 0);
          await tester.pump(PopIn.duration ~/ 3);
          expect(scaleOf(tester), greaterThan(0));
          await tester.pumpAndSettle();
          expect(scaleOf(tester), 1);
        },
      );

      testWidgets(
        'without animations, it is there at once',
        (tester) async {
          await tester.pumpWidget(popIn(reduceMotion: true));
          await tester.pump();
          expect(scaleOf(tester), 1);
        },
      );
    },
  );
}
