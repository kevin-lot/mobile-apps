/// The mini player, and the full player that comes up from it.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/playback_failure.dart';
import 'package:podkast/src/ui/artwork.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/player/player_actions.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/player/queue_screen.dart';
import 'package:podkast/src/ui/player/side_player.dart';
import 'package:podkast/src/ui/progress_outline.dart';
import 'package:shared_ui/layout.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';
import '../../support/player_on_page.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'the artwork outline fills as the episode plays',
    (tester) async {
      final app = await pumpPlayer(tester, playing: false);
      final mini = find.byType(MiniPlayer);
      expect(outlineIn(tester, mini), 0);

      await playNullSafety(tester, app);
      expect(outlineIn(tester, mini), 0);

      // Half of the 42 minutes.
      app.playback.position.value = const Duration(minutes: 21);
      await tester.pump();
      expect(outlineIn(tester, mini), 0.5);
      // In the place of the old artwork: the bar keeps its height.
      final miniOutline = find.descendant(
        matching: find.byType(ProgressOutline),
        of: mini,
      );
      expect(
        tester.getSize(miniOutline),
        const Size.square(56),
      );
      // Thin on the small artwork, thicker on the large one.
      expect(
        tester.widget<ProgressOutline>(miniOutline).strokeWidth,
        2,
      );
      expect(
        tester.getSize(find.descendant(matching: find.byType(Artwork), of: mini)),
        const Size.square(48),
      );

      await tester.tap(mini);
      await settle(tester);
      final player = find.byType(PlayerScreen);
      expect(outlineIn(tester, player), 0.5);
      final outline = tester.getRect(
        find.descendant(
          matching: find.byType(ProgressOutline),
          of: player,
        ),
      );
      final artwork = tester.getRect(
        find.descendant(
          matching: find.byType(Artwork),
          of: player,
        ),
      );
      expect(artwork.center, outline.center);
      expect(artwork.width, lessThan(outline.width));
      expect(
        tester
            .widget<ProgressOutline>(
              find.descendant(
                matching: find.byType(ProgressOutline),
                of: player,
              ),
            )
            .strokeWidth,
        4,
      );
    },
  );

  testWidgets(
    'the mini player shows its podcast, pauses and plays',
    (
      tester,
    ) async {
      final app = await pumpPlayer(tester);
      final playback = app.playback;
      final miniPlayer = find.byType(MiniPlayer);
      expect(
        find.descendant(
          matching: find.text('Dart Weekly'),
          of: miniPlayer,
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(
          matching: find.byTooltip('Pause'),
          of: miniPlayer,
        ),
      );
      await tester.pump();
      expect(playback.calls.last, 'pause');
      expect(
        find.descendant(
          matching: find.byTooltip('Play'),
          of: miniPlayer,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'shows playback errors in the mini player',
    (tester) async {
      final app = await pumpPlayer(tester);
      final playback = app.playback;

      playback.status.value = playback.status.value.copyWith(
        error: const EpisodeNotLoaded('Source error'),
        playing: false,
      );
      await tester.pump();
      expect(
        find.descendant(
          matching: find.text('Source error'),
          of: find.byType(MiniPlayer),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'mini player: +10 s after play, the height of the bottom bars',
    (
      tester,
    ) async {
      final app = await pumpPlayer(tester);
      final playback = app.playback;

      final mini = find.byType(MiniPlayer);

      // Order in the bar: back 10, play/pause, forward 10.
      double x(String tooltip) {
        return tester
            .getCenter(
              find.descendant(
                matching: find.byTooltip(tooltip),
                of: mini,
              ),
            )
            .dx;
      }

      expect(
        x('Back 10 seconds'),
        lessThan(x('Pause')),
      );
      expect(
        x('Pause'),
        lessThan(x('Forward 10 seconds')),
      );

      await tester.tap(
        find.descendant(
          matching: find.byTooltip('Forward 10 seconds'),
          of: mini,
        ),
      );
      await tester.pump();
      expect(playback.calls.last, 'seekBy 10');
      // As the bar at the bottom of the other app.
      expect(
        tester.getSize(mini).height,
        bottomBarHeight,
      );
    },
  );

  testWidgets(
    'the player empties: its episode goes down out of the bar',
    (
      tester,
    ) async {
      final app = await pumpPlayer(tester);
      final mini = find.byType(MiniPlayer);
      final state = tester.state(mini);
      Finder inMini(String text) {
        return find.descendant(matching: find.text(text), of: mini);
      }

      final top = tester.getTopLeft(inMini('Null safety deep dive')).dy;

      app.playback.nowPlaying.value = null;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      // On its way down, the bar empty coming up.
      expect(
        tester.getTopLeft(inMini('Null safety deep dive')).dy,
        greaterThan(top),
      );
      expect(
        inMini('Nothing playing'),
        findsOneWidget,
      );

      await settle(tester);
      expect(
        inMini('Null safety deep dive'),
        findsNothing,
      );
      // The same bar: it kept its state.
      expect(tester.state(mini), same(state));
    },
  );

  testWidgets(
    'the mini player is idle without an episode',
    (
      tester,
    ) async {
      await pumpPlayer(tester, playing: false);
      final mini = find.byType(MiniPlayer);
      expect(mini, findsOneWidget);
      expect(
        find.descendant(
          matching: find.text('Nothing playing'),
          of: mini,
        ),
        findsOneWidget,
      );
      final play = tester.widget<IconButton>(
        find.descendant(
          matching: find.widgetWithIcon(IconButton, Icons.play_arrow),
          of: mini,
        ),
      );
      expect(play.onPressed, isNull);

      // Nothing to open.
      await tester.fling(mini, const Offset(0, -300), 1000);
      await settle(tester);
      expect(find.byType(PlayerScreen), findsNothing);
    },
  );

  testWidgets(
    'swipe the mini player up to open, the player down to close',
    (
      tester,
    ) async {
      await pumpPlayer(tester);

      await tester.fling(
        find.byType(MiniPlayer),
        const Offset(0, -300),
        1000,
      );
      await settle(tester);
      expect(
        find.byType(PlayerScreen),
        findsOneWidget,
      );

      // Swipe the sheet down by its artwork.
      await tester.fling(
        find.descendant(
          matching: find.byType(Artwork),
          of: find.byType(PlayerScreen),
        ),
        const Offset(0, 500),
        1500,
      );
      await settle(tester);
      expect(find.byType(PlayerScreen), findsNothing);
    },
  );

  testWidgets(
    'the phone turned on its side: the player and Up next close',
    (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await pumpPlayer(tester);
      await app.playback.addToQueue(
        PodcastEpisode(
          dartPodcast,
          olderEpisode,
        ),
      );
      await settle(tester);
      // Opened by a drag: the route has the controller of the mini player.
      await tester.fling(
        find.byType(MiniPlayer),
        const Offset(0, -300),
        1000,
      );
      await settle(tester);
      await tester.ensureVisible(find.text('Up next (1)'));
      await tester.tap(find.text('Up next (1)'));
      await settle(tester);
      expect(find.byType(QueueScreen), findsOneWidget);

      // On its side: the side player takes the place of the mini player.
      tester.view.physicalSize = const Size(915, 412);
      await settle(tester);
      expect(find.byType(QueueScreen), findsNothing);
      expect(find.byType(PlayerScreen), findsNothing);
      expect(find.byType(MiniPlayer), findsNothing);
      expect(find.byType(SidePlayer), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the player follows a slow drag of the mini player',
    (
      tester,
    ) async {
      await pumpPlayer(tester);
      final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;

      /// Drags the mini player up by [distance], slowly, and lets go.
      Future<void> dragUp(double distance) async {
        final gesture = await tester.startGesture(tester.getCenter(find.byType(MiniPlayer)));
        for (var moved = 0.0; moved < distance; moved += 20) {
          await gesture.moveBy(const Offset(0, -20));
          await tester.pump(const Duration(milliseconds: 50));
        }
        // Held: the sheet is where the finger is, part of the way up.
        final top = tester.getTopLeft(find.byType(PlayerScreen)).dy;
        expect(top, greaterThan(height * 0.2));
        expect(top, lessThan(height - distance * 0.5));
        final barrier = barrierIn(tester);
        expect(barrier, greaterThan(0));
        await tester.pump(const Duration(milliseconds: 300));
        await gesture.up();
        await tester.pump();
        // From where the finger let it go: the sheet and the barrier do not
        // jump.
        expect(
          (tester.getTopLeft(find.byType(PlayerScreen)).dy - top).abs(),
          lessThan(30),
        );
        expect(
          barrierIn(tester),
          closeTo(barrier, 0.03),
        );
        await settle(tester);
      }

      // Let go low: it closes.
      await dragUp(height * 0.25);
      expect(find.byType(PlayerScreen), findsNothing);

      // Let go past 40 %: it opens.
      await dragUp(height * 0.6);
      expect(
        find.byType(PlayerScreen),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.byType(PlayerScreen)).dy,
        lessThan(height * 0.2),
      );
    },
  );

  testWidgets(
    'the strip of the handle has the colours of the podcast from '
    'the start of a drag',
    (tester) async {
      await pumpPlayer(tester);
      await settle(tester);
      final podcast = Theme.of(tester.element(find.byType(ProgressOutline).last)).colorScheme;
      final screen = Theme.of(tester.element(find.text('Page'))).colorScheme;
      expect(podcast.surface, isNot(screen.surface));

      void expectPodcastColors() {
        final sheet = find.ancestor(
          matching: find.byType(BottomSheet),
          of: find.byType(PlayerScreen),
        );
        final frame = find
            .descendant(
              matching: find.byType(Material),
              of: sheet,
            )
            .first;
        expect(
          tester.widget<Material>(frame).color,
          podcast.surface,
        );
        // The handle: 32 wide, 4 high.
        final colors = [
          for (final box in tester.widgetList<DecoratedBox>(
            find.descendant(
              matching: find.byType(DecoratedBox),
              of: sheet,
            ),
          ))
            if (box.decoration case BoxDecoration(:final color?)) color,
        ];
        expect(
          colors,
          contains(podcast.onSurfaceVariant),
        );
        expect(
          colors,
          isNot(contains(screen.onSurfaceVariant)),
        );
      }

      final finger = await tester.startGesture(tester.getCenter(find.byType(MiniPlayer)));
      for (var moved = 0; moved < 400; moved += 20) {
        await finger.moveBy(const Offset(0, -20));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expectPodcastColors();
      await tester.pump(const Duration(milliseconds: 300));
      await finger.up();
      await tester.pump();
      expectPodcastColors();
      await settle(tester);
      expectPodcastColors();
    },
  );

  testWidgets(
    'back while the player rises after a drag: it goes down from '
    'there',
    (tester) async {
      await pumpPlayer(tester);
      final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      final player = find.byType(PlayerScreen);

      final finger = await tester.startGesture(tester.getCenter(find.byType(MiniPlayer)));
      for (var moved = 0.0; moved < height * 0.5; moved += 20) {
        await finger.moveBy(const Offset(0, -20));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 300));
      await finger.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      final rising = tester.getTopLeft(player).dy;

      await tester.binding.handlePopRoute();
      await tester.pump();
      // It turns back where it is: no jump up.
      expect(
        tester.getTopLeft(player).dy,
        greaterThan(rising - 10),
      );
      await settle(tester);
      expect(player, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a drag of the mini player without animations: the player '
    'opens, and takes taps',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpPlayer(tester);

      await tester.timedDrag(
        find.byType(MiniPlayer),
        const Offset(0, -400),
        Durations.long4,
      );
      await settle(tester);
      final player = find.byType(PlayerScreen);
      expect(player, findsOneWidget);
      await tester.tap(
        find.descendant(
          matching: find.byType(QueueButton),
          of: player,
        ),
      );
      await settle(tester);
      expect(find.byType(QueueScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the player empties during a drag of the mini player: no '
    'sheet stays',
    (tester) async {
      final app = await pumpPlayer(tester);

      final finger = await tester.startGesture(tester.getCenter(find.byType(MiniPlayer)));
      for (var moved = 0; moved < 200; moved += 20) {
        await finger.moveBy(const Offset(0, -20));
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
    'two quick drags of the mini player leave no sheet behind',
    (
      tester,
    ) async {
      await pumpPlayer(tester);

      // The second drag starts while the first sheet goes back.
      await tester.drag(
        find.byType(MiniPlayer),
        const Offset(0, -100),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.drag(
        find.byType(MiniPlayer),
        const Offset(0, -100),
      );
      await settle(tester);
      expect(find.byType(PlayerScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'without animations, the player opens at once',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpPlayer(tester);

      await tester.tap(find.byType(MiniPlayer));
      await tester.pump();
      await tester.pump();
      final height = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      expect(
        tester.getTopLeft(find.byType(PlayerScreen)).dy,
        lessThan(height * 0.2),
      );
    },
  );

  testWidgets(
    'pulling the queue list down past its top closes it',
    (
      tester,
    ) async {
      final app = await pumpPlayer(tester);
      final playback = app.playback;
      await playback.addToQueue(
        PodcastEpisode(
          dartPodcast,
          olderEpisode,
        ),
      );
      await settle(tester);
      await tester.tap(find.byType(MiniPlayer));
      await settle(tester);
      await tester.ensureVisible(find.text('Up next (1)'));
      await tester.tap(find.text('Up next (1)'));
      await settle(tester);
      expect(find.byType(QueueScreen), findsOneWidget);

      await tester.drag(
        find.descendant(
          matching: find.text('Now playing'),
          of: find.byType(QueueScreen),
        ),
        const Offset(0, 300),
      );
      await settle(tester);
      expect(find.byType(QueueScreen), findsNothing);
      expect(
        find.byType(PlayerScreen),
        findsOneWidget,
      );
    },
  );
}
