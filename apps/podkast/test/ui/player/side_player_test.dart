/// The side player (landscape), and the full player that comes from it.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/artwork.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/player/player_actions.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/player/queue_screen.dart';
import 'package:podkast/src/ui/player/side_player.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';
import '../../support/player_on_page.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  void phoneOnItsSide(WidgetTester tester) {
    tester.view.physicalSize = const Size(900, 400);
    tester.view.devicePixelRatio = 1;
    // The status bar on top, the gesture bar under.
    tester.view.padding = const FakeViewPadding(bottom: 16, top: 24);
    addTearDown(tester.view.reset);
  }

  testWidgets(
    'the player is a column on the left of the page',
    (
      tester,
    ) async {
      phoneOnItsSide(tester);
      final app = await pumpPlayer(tester, playing: false);
      expect(find.byType(SidePlayer), findsOneWidget);
      expect(find.byType(MiniPlayer), findsNothing);
      expect(
        find.text('Nothing playing'),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.byType(SidePlayer)).dx,
        lessThan(tester.getTopLeft(find.text('Page')).dx),
      );

      await playNullSafety(tester, app);
      expect(tester.takeException(), isNull);
      expect(find.byType(SidePlayer), findsOneWidget);
      app.playback.position.value = const Duration(minutes: 21);
      await tester.pump();
      expect(
        outlineIn(tester, find.byType(SidePlayer)),
        0.5,
      );
      // The thin bar runs down the right edge, from the top.
      final bar = find.descendant(
        matching: find.byType(LinearProgressIndicator),
        of: find.byType(SidePlayer),
      );
      expect(
        tester.widget<LinearProgressIndicator>(bar).value,
        0.5,
      );
      final side = tester.getRect(find.byType(SidePlayer));
      final line = tester.getRect(bar);
      expect(line.width, 2);
      expect(line.right, side.right);
      // The full height: under the status bar and the gesture bar too.
      expect(line.top, side.top);
      expect(line.bottom, side.bottom);
      expect(
        tester
            .widget<RotatedBox>(
              find.ancestor(
                matching: find.byType(RotatedBox),
                of: bar,
              ),
            )
            .quarterTurns,
        1,
      );
      expect(
        find.descendant(
          matching: find.text('Null safety deep dive'),
          of: find.byType(SidePlayer),
        ),
        findsOneWidget,
      );

      // Its buttons work, a tap elsewhere opens the full player.
      await tester.tap(
        find.descendant(
          matching: find.byTooltip('Forward 10 seconds'),
          of: find.byType(SidePlayer),
        ),
      );
      await tester.pump();
      await tester.tap(
        find.descendant(
          matching: find.text('Dart Weekly'),
          of: find.byType(SidePlayer),
        ),
      );
      await settle(tester);
      expect(
        find.byType(PlayerScreen),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the full player puts the artwork beside the controls',
    (
      tester,
    ) async {
      phoneOnItsSide(tester);
      await pumpPlayer(tester);
      await tester.tap(find.byType(SidePlayer));
      await settle(tester);

      final player = find.byType(PlayerScreen);
      final art = find.descendant(
        matching: find.byType(Artwork),
        of: player,
      );
      final seek = find.descendant(
        matching: find.byType(Slider),
        of: player,
      );
      expect(
        tester.getCenter(art).dx,
        lessThan(tester.getTopLeft(seek).dx),
      );
      // The titles under the artwork, the controls alone on the right.
      final title = find.descendant(
        matching: find.text('Null safety deep dive'),
        of: player,
      );
      expect(
        tester.getTopLeft(title).dy,
        greaterThan(tester.getBottomLeft(art).dy),
      );
      expect(
        tester.getCenter(title).dx,
        lessThan(tester.getTopLeft(seek).dx),
      );
      // Every control on screen, without scrolling.
      expect(
        find.descendant(
          matching: find.byType(Scrollable),
          of: player,
        ),
        findsNothing,
      );
      final cast = find.descendant(
        matching: find.byTooltip('Up next'),
        of: player,
      );
      expect(
        tester.getBottomLeft(cast).dy,
        lessThanOrEqualTo(400),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the full player comes from the left; a swipe left closes it',
    (
      tester,
    ) async {
      phoneOnItsSide(tester);
      await pumpPlayer(tester);
      final player = find.byType(PlayerScreen);
      final art = find.descendant(
        matching: find.byType(Artwork),
        of: player,
      );
      Future<void> open() async {
        await tester.tap(find.byType(SidePlayer));
        await settle(tester);
      }

      double artWidth() {
        return tester.getBottomRight(art).dx - tester.getTopLeft(art).dx;
      }

      await tester.tap(find.byType(SidePlayer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // On its way in: from the left, not from below.
      expect(
        tester.getTopLeft(player).dx,
        lessThan(0),
      );
      expect(tester.getTopLeft(player).dy, 0);
      // The artwork slides with the sheet: it does not grow from a corner.
      final comingIn = artWidth();
      await settle(tester);
      expect(tester.getTopLeft(player), Offset.zero);
      expect(artWidth(), moreOrLessEquals(comingIn));

      // A slow swipe of less than half the width: the player comes back.
      await tester.timedDrag(
        art,
        const Offset(-300, 0),
        Durations.long4,
      );
      await settle(tester);
      expect(tester.getTopLeft(player), Offset.zero);

      // A slow swipe of more than half the width closes it.
      await tester.timedDrag(
        art,
        const Offset(-600, 0),
        Durations.extralong4,
      );
      await settle(tester);
      expect(player, findsNothing);
      expect(find.byType(SidePlayer), findsOneWidget);

      await open();
      await tester.fling(art, const Offset(-200, 0), 1500);
      await settle(tester);
      expect(player, findsNothing);

      // The seek bar keeps its own swipes.
      await open();
      await tester.drag(
        find.descendant(
          matching: find.byType(Slider),
          of: player,
        ),
        const Offset(-200, 0),
      );
      await settle(tester);
      expect(tester.getTopLeft(player), Offset.zero);

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(player, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the player from the left has the frame of the bottom sheet',
    (
      tester,
    ) async {
      phoneOnItsSide(tester);
      final app = await pumpPlayer(tester);
      await tester.tap(find.byType(SidePlayer));
      await settle(tester);
      final player = find.byType(PlayerScreen);

      // The corners of the bottom sheet, on the right.
      final frame = find
          .ancestor(
            matching: find.byType(Material),
            of: player,
          )
          .first;
      expect(
        tester.widget<Material>(frame).shape,
        const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(
            right: Radius.circular(28),
          ),
        ),
      );
      // Its handle on the right edge, tall and thin, then a gap to the edge.
      final handle = find.descendant(
        matching: find.byWidgetPredicate(
          (widget) => widget is SizedBox && widget.width == 4 && widget.height == 32,
        ),
        of: frame,
      );
      expect(
        tester.getCenter(handle).dx,
        900 - 24 - 24,
      );
      expect(
        tester.getTopRight(player).dx,
        900 - 24 - 48,
      );
      // The screen under it, darker, as under a bottom sheet.
      expect(
        tester.widgetList<ModalBarrier>(find.byType(ModalBarrier)).map((barrier) => barrier.color),
        contains(Colors.black54),
      );
      // The colours of the podcast, as the side player has them: no strip
      // of another colour beside the player.
      final podcast = Theme.of(tester.element(find.byType(SidePlayer)));
      final screen = Theme.of(tester.element(find.text('Page')));
      expect(
        podcast.colorScheme.surface,
        isNot(screen.colorScheme.surface),
      );
      expect(
        tester.widget<Material>(frame).color,
        podcast.colorScheme.surface,
      );
      // The next episode is of another podcast: the frame follows the player.
      app.playback.nowPlaying.value = PodcastEpisode(trendingPodcast, nullSafetyEpisode);
      await settle(tester);
      final next = Theme.of(tester.element(find.byType(SidePlayer)));
      expect(
        next.colorScheme.surface,
        isNot(podcast.colorScheme.surface),
      );
      expect(
        tester.widget<Material>(frame).color,
        next.colorScheme.surface,
      );

      // TalkBack: under "Up next", the handle does not close "Up next".
      final dismiss = find.descendant(
        matching: find.bySemanticsLabel('Dismiss'),
        of: frame,
      );
      void tapHandle() {
        tester.widget<Semantics>(dismiss).properties.onTap?.call();
      }

      await tester.tap(find.byType(QueueButton));
      await settle(tester);
      tapHandle();
      await settle(tester);
      expect(find.byType(QueueScreen), findsOneWidget);
      expect(player, findsOneWidget);

      // On top, a tap on the handle closes the player.
      await tester.binding.handlePopRoute();
      await settle(tester);
      tapHandle();
      await settle(tester);
      expect(player, findsNothing);

      // A tap on the screen under it closes it too.
      await tester.tap(find.byType(SidePlayer));
      await settle(tester);
      await tester.tapAt(const Offset(900 - 8, 200));
      await settle(tester);
      expect(player, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the phone turned upright: the player and Up next close',
    (
      tester,
    ) async {
      phoneOnItsSide(tester);
      final app = await pumpPlayer(tester);
      await app.playback.addToQueue(
        PodcastEpisode(
          dartPodcast,
          olderEpisode,
        ),
      );
      await settle(tester);
      await tester.tap(find.byType(SidePlayer));
      await settle(tester);
      await tester.tap(
        find.descendant(
          matching: find.byTooltip('Up next'),
          of: find.byType(PlayerScreen),
        ),
      );
      await settle(tester);
      expect(find.byType(QueueScreen), findsOneWidget);

      tester.view.physicalSize = const Size(400, 900);
      await settle(tester);
      expect(find.byType(QueueScreen), findsNothing);
      expect(find.byType(PlayerScreen), findsNothing);
      // Back to the screen under them, with the mini player.
      expect(
        find.text('Null safety deep dive'),
        findsWidgets,
      );
      expect(find.byType(MiniPlayer), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a swipe while the player comes in: it does not jump',
    (
      tester,
    ) async {
      phoneOnItsSide(tester);
      await pumpPlayer(tester);
      final player = find.byType(PlayerScreen);

      await tester.tap(find.byType(SidePlayer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final before = tester.getTopLeft(player).dx;
      final finger = await tester.startGesture(const Offset(700, 200));
      await finger.moveBy(const Offset(-30, 0));
      await tester.pump();
      expect(
        tester.getTopLeft(player).dx,
        inInclusiveRange(before - 31, before),
      );
      await finger.up();
      await settle(tester);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a drag of the side player to the right opens the player',
    (
      tester,
    ) async {
      phoneOnItsSide(tester);
      await pumpPlayer(tester);
      final player = find.byType(PlayerScreen);

      /// Drags the side player right by [distance], slowly, and lets go.
      Future<void> dragRight(double distance) async {
        final finger = await tester.startGesture(tester.getCenter(find.byType(SidePlayer)));
        for (var moved = 0.0; moved < distance; moved += 20) {
          await finger.moveBy(const Offset(20, 0));
          await tester.pump(const Duration(milliseconds: 50));
        }
        // Held: the sheet follows the finger, from the left edge.
        final left = tester.getTopLeft(player).dx;
        expect(
          left,
          inInclusiveRange(-900 + distance - 30, -900 + distance),
        );
        expect(tester.getTopLeft(player).dy, 0);
        final barrier = barrierIn(tester);
        expect(barrier, greaterThan(0));
        await tester.pump(const Duration(milliseconds: 300));
        await finger.up();
        await tester.pump();
        // From where the finger let it go: the sheet and the barrier do not
        // jump.
        expect(
          (tester.getTopLeft(player).dx - left).abs(),
          lessThan(30),
        );
        expect(
          barrierIn(tester),
          closeTo(barrier, 0.03),
        );
        await settle(tester);
      }

      // Let go before 40 %: it goes back.
      await dragRight(200);
      expect(player, findsNothing);

      // Let go past 40 %: it opens.
      await dragRight(500);
      expect(tester.getTopLeft(player), Offset.zero);

      // A swipe left still closes it.
      await tester.fling(
        find.descendant(
          matching: find.byType(Artwork),
          of: player,
        ),
        const Offset(-200, 0),
        1500,
      );
      await settle(tester);
      expect(player, findsNothing);

      // A fast fling to the right opens it too.
      await tester.fling(
        find.byType(SidePlayer),
        const Offset(100, 0),
        1500,
      );
      await settle(tester);
      expect(tester.getTopLeft(player), Offset.zero);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a drag of the side player without animations: the player '
    'opens, and takes taps',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      phoneOnItsSide(tester);
      await pumpPlayer(tester);

      await tester.timedDrag(
        find.byType(SidePlayer),
        const Offset(500, 0),
        Durations.long4,
      );
      await settle(tester);
      final player = find.byType(PlayerScreen);
      expect(tester.getTopLeft(player), Offset.zero);
      // No gesture left on: the routes take the taps again.
      final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
      expect(navigator.userGestureInProgress, isFalse);
      await tester.tap(
        find.descendant(
          matching: find.byTooltip('Up next'),
          of: player,
        ),
      );
      await settle(tester);
      expect(find.byType(QueueScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the player empties during a drag of the side player: no '
    'sheet stays',
    (tester) async {
      phoneOnItsSide(tester);
      final app = await pumpPlayer(tester);

      final finger = await tester.startGesture(tester.getCenter(find.byType(SidePlayer)));
      for (var moved = 0; moved < 200; moved += 20) {
        await finger.moveBy(const Offset(20, 0));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(barrierIn(tester), greaterThan(0));
      app.playback.nowPlaying.value = null;
      await tester.pump();
      await finger.up();
      await settle(tester);
      expect(find.byType(PlayerScreen), findsNothing);
      expect(barrierIn(tester), 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'two quick drags of the side player leave no sheet behind',
    (
      tester,
    ) async {
      phoneOnItsSide(tester);
      await pumpPlayer(tester);

      // The second drag starts while the first sheet goes back.
      await tester.drag(
        find.byType(SidePlayer),
        const Offset(100, 0),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.drag(
        find.byType(SidePlayer),
        const Offset(100, 0),
      );
      await settle(tester);
      expect(find.byType(PlayerScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '"Up next" comes from the left, as the player',
    (tester) async {
      phoneOnItsSide(tester);
      final app = await pumpPlayer(tester);
      await app.playback.addToQueue(
        PodcastEpisode(
          dartPodcast,
          olderEpisode,
        ),
      );
      await settle(tester);
      await tester.tap(find.byType(SidePlayer));
      await settle(tester);
      final queue = find.byType(QueueScreen);

      await tester.tap(
        find.descendant(
          matching: find.byTooltip('Up next'),
          of: find.byType(PlayerScreen),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // On its way in: from the left, not from below.
      expect(tester.getTopLeft(queue).dx, lessThan(0));
      await settle(tester);
      expect(tester.getTopLeft(queue).dx, 0);
      // Its colour from top to bottom: no strip of the frame.
      expect(tester.getTopLeft(queue).dy, 0);
      expect(tester.getBottomLeft(queue).dy, 400);
      // The list clear of the status bar.
      expect(
        tester.getTopLeft(find.text('Now playing')).dy,
        greaterThanOrEqualTo(24),
      );

      // A swipe left closes it, back to the player.
      await tester.fling(
        find.text('Now playing'),
        const Offset(-200, 0),
        1500,
      );
      await settle(tester);
      expect(queue, findsNothing);
      expect(
        tester.getTopLeft(find.byType(PlayerScreen)),
        Offset.zero,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final animated in [true, false]) {
    testWidgets(
      'the player empties during a swipe: it closes, and the '
      'swipe ends (animations: $animated)',
      (tester) async {
        phoneOnItsSide(tester);
        tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
          disableAnimations: !animated,
        );
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        final app = await pumpPlayer(tester);
        await tester.tap(find.byType(SidePlayer));
        await settle(tester);

        final finger = await tester.startGesture(const Offset(700, 200));
        await finger.moveBy(const Offset(-40, 0));
        await tester.pump();
        app.playback.nowPlaying.value = null;
        await tester.pump();
        await finger.moveBy(const Offset(40, 0));
        await tester.pump();
        await finger.up();
        await settle(tester);
        expect(find.byType(PlayerScreen), findsNothing);
        expect(
          tester.state<NavigatorState>(find.byType(Navigator).first).userGestureInProgress,
          isFalse,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'the player from the left: at once without animations, and '
    'it closes when it empties',
    (tester) async {
      phoneOnItsSide(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final app = await pumpPlayer(tester);

      await tester.tap(find.byType(SidePlayer));
      await tester.pump();
      await tester.pump();
      expect(
        tester.getTopLeft(find.byType(PlayerScreen)),
        Offset.zero,
      );

      app.playback.nowPlaying.value = null;
      await settle(tester);
      expect(find.byType(PlayerScreen), findsNothing);
      expect(
        find.text('Nothing playing'),
        findsOneWidget,
      );
    },
  );
}
