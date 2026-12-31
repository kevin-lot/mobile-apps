/// The players: mini, side (landscape) and full, and their sheets.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/playback_failure.dart';
import 'package:podkast/src/playback/sleep_timer.dart';
import 'package:podkast/src/ui/artwork.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/player/player_actions.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/player/queue_screen.dart';
import 'package:podkast/src/ui/player/side_player.dart';
import 'package:podkast/src/ui/podcast/podcast_screen.dart';
import 'package:podkast/src/ui/progress_outline.dart';
import 'package:podkast/src/ui/progress_play_button.dart';
import 'package:shared_ui/layout.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// The played share shown by the outline of the artwork under [of].
  double outlineIn(
    WidgetTester tester,
    Finder of,
  ) {
    return tester
        .widget<ProgressOutline>(
          find.descendant(
            matching: find.byType(ProgressOutline),
            of: of,
          ),
        )
        .fraction;
  }

  /// The alpha of the darkest black barrier on screen: 0 without one.
  double barrierIn(WidgetTester tester) {
    return tester
        .widgetList<ColoredBox>(find.byType(ColoredBox))
        .map((box) => box.color)
        .where((color) => color.r == 0 && color.g == 0 && color.b == 0)
        .fold(
          0,
          (darkest, color) => color.a > darkest ? color.a : darkest,
        );
  }

  testWidgets(
    'the artwork outline fills as the episode plays',
    (tester) async {
      final app = await pumpApp(tester);
      final mini = find.byType(MiniPlayer);
      expect(outlineIn(tester, mini), 0);

      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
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
    'plays an episode and controls it from the mini player',
    (
      tester,
    ) async {
      final app = await pumpApp(tester);
      final playback = app.playback;
      await openDartWeekly(tester);

      await tester.episode('Null safety deep dive').tap();
      expect(playback.calls, ['playEpisode 1']);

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

      // The mini player follows navigation back to the home screen.
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(MiniPlayer), findsOneWidget);
      expect(
        find.text('Null safety deep dive'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'full player seeks, skips and changes speed',
    (tester) async {
      final app = await pumpApp(tester);
      final playback = app.playback;
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();

      await tester.episode('Null safety deep dive').openPlayer();
      expect(find.text('0:00'), findsOneWidget);
      expect(find.text('-42:00'), findsOneWidget);
      // Fits the screen: nothing scrolls vertically.
      expect(
        find.descendant(
          matching: find.byType(SingleChildScrollView),
          of: find.byType(PlayerScreen),
        ),
        findsNothing,
      );

      await tester.tap(find.byTooltip('Forward 10 seconds').last);
      await tester.pump();
      expect(playback.calls.last, 'seekBy 10');
      expect(find.text('0:10'), findsOneWidget);
      expect(find.text('-41:50'), findsOneWidget);

      await tester.tap(find.byTooltip('Back 10 seconds').last);
      await tester.pump();
      expect(playback.calls.last, 'seekBy -10');

      // Drag the seek bar to the middle.
      await tester.tap(find.byType(Slider));
      await settle(tester);
      expect(playback.calls.last, startsWith('seek '));
      final seconds = int.parse(playback.calls.last.split(' ').last);
      expect(seconds, closeTo(21 * 60, 60));

      // Second row of controls: below the fold of the 800x600 test screen.
      await tester.ensureVisible(find.byTooltip('Playback speed'));
      await settle(tester);
      await tester.tap(find.byTooltip('Playback speed'));
      await settle(tester);
      await tester.tap(find.text('1.2×').last);
      await settle(tester);
      expect(playback.calls.last, 'changeSpeed 1.2');
      expect(find.text('1.2×'), findsOneWidget);

      // A boost, for this podcast.
      await tester.tap(find.byTooltip('Volume boost'));
      await settle(tester);
      await tester.tap(find.text('+10 dB').last);
      await settle(tester);
      expect(playback.calls.last, 'setBoost 10');
      expect(find.text('+10 dB'), findsOneWidget);

      // "Turn off", as for the sleep timer: back to "Speed".
      await tester.tap(find.byTooltip('Playback speed'));
      await settle(tester);
      await tester.tap(find.text('Turn off').last);
      await settle(tester);
      expect(playback.calls.last, 'changeSpeed 1.0');
      expect(find.text('Speed'), findsOneWidget);

      // No close button: the sheet is swiped down (or closed with back).
      expect(
        find.byIcon(Icons.keyboard_arrow_down),
        findsNothing,
      );
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(PlayerScreen), findsNothing);
    },
  );

  testWidgets(
    'full player: play/pause and skips are on the artwork',
    (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
      await tester.episode('Null safety deep dive').openPlayer();

      final player = find.byType(PlayerScreen);
      final artwork = tester.getRect(
        find.descendant(
          matching: find.byType(Artwork),
          of: player,
        ),
      );
      Finder button(String tooltip) {
        return find.descendant(
          matching: find.byTooltip(tooltip),
          of: player,
        );
      }

      for (final tooltip in ['Back 10 seconds', 'Pause', 'Forward 10 seconds']) {
        expect(button(tooltip), findsOneWidget);
        expect(
          artwork.contains(tester.getCenter(button(tooltip))),
          isTrue,
        );
      }
      // A little see-through: the artwork shows under the buttons.
      final colors = Theme.of(tester.element(button('Pause'))).colorScheme;
      expect(
        colors.primary.a,
        inExclusiveRange(0.9, 1),
      );
      expect(
        colors.onSurfaceVariant.a,
        inExclusiveRange(0.9, 1),
      );
      expect(
        find.ancestor(
          matching: find.byType(Opacity),
          of: button('Pause'),
        ),
        findsNothing,
      );
      // Above the seek bar, not under it.
      expect(
        tester.getCenter(button('Pause')).dy,
        lessThan(tester.getTopLeft(find.byType(Slider)).dy),
      );

      // A tap on the artwork, beside the buttons, pauses, then plays.
      final corner = artwork.topLeft + const Offset(20, 20);
      await tester.tapAt(corner);
      await tester.pump();
      expect(app.playback.calls.last, 'pause');
      await tester.tapAt(corner);
      await tester.pump();
      expect(app.playback.calls.last, 'play');
    },
  );

  group(
    'landscape',
    () {
      void phoneOnItsSide(WidgetTester tester) {
        tester.view.physicalSize = const Size(900, 400);
        tester.view.devicePixelRatio = 1;
        // The status bar on top, the gesture bar under.
        tester.view.padding = const FakeViewPadding(bottom: 16, top: 24);
        addTearDown(tester.view.reset);
      }

      testWidgets(
        'the player is a column on the left of every screen',
        (
          tester,
        ) async {
          phoneOnItsSide(tester);
          final app = await pumpApp(tester);
          expect(find.byType(SidePlayer), findsOneWidget);
          expect(find.byType(MiniPlayer), findsNothing);
          expect(
            find.text('Nothing playing'),
            findsOneWidget,
          );
          expect(
            tester.getTopLeft(find.byType(SidePlayer)).dx,
            lessThan(tester.getTopLeft(find.byTooltip('Settings')).dx),
          );

          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
        'turning the phone keeps a podcast page as it was',
        (
          tester,
        ) async {
          tester.view.physicalSize = const Size(400, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await pumpApp(tester);
          await openDartWeekly(tester);
          expect(
            find.text('Null safety deep dive'),
            findsOneWidget,
          );
          expect(find.byType(MiniPlayer), findsOneWidget);

          for (final size in [const Size(900, 400), const Size(400, 900)]) {
            tester.view.physicalSize = size;
            await settle(tester);
            expect(tester.takeException(), isNull);
            expect(
              find.byType(CircularProgressIndicator),
              findsNothing,
            );
            expect(
              find.text('Null safety deep dive'),
              findsOneWidget,
            );
            expect(
              find.textContaining('/ 2 played'),
              findsOneWidget,
            );
          }
        },
      );

      testWidgets(
        'the full player puts the artwork beside the controls',
        (
          tester,
        ) async {
          phoneOnItsSide(tester);
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
          final app = await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
          final screen = Theme.of(tester.element(find.byType(PodcastScreen)));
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
          final app = await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();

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
          final app = await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();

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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();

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
          final app = await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
            final app = await pumpApp(tester);
            await openDartWeekly(tester);
            await tester.episode('Null safety deep dive').tap();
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
          final app = await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();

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
    },
  );

  testWidgets(
    'the artwork rests in pause; the thumb glides on +10 s',
    (
      tester,
    ) async {
      await pumpApp(tester);
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
      await tester.tap(find.byType(MiniPlayer));
      await settle(tester);

      double artworkScale() {
        return tester
            .widget<AnimatedScale>(
              find.descendant(
                matching: find.byType(AnimatedScale),
                of: find.byType(PlayerScreen),
              ),
            )
            .scale;
      }

      expect(artworkScale(), 1);
      await tester.tap(find.byTooltip('Pause').last);
      await settle(tester);
      expect(artworkScale(), lessThan(1));

      double thumb() {
        return tester.widget<Slider>(find.byType(Slider)).value;
      }

      expect(thumb(), 0);
      await tester.tap(find.byTooltip('Forward 10 seconds').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(thumb(), inExclusiveRange(0, 10000));
      await settle(tester);
      expect(thumb(), 10000);
    },
  );

  testWidgets(
    'shows playback errors in the mini player',
    (tester) async {
      final app = await pumpApp(tester);
      final playback = app.playback;
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();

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
    'mini player: +10 s after play, same height on every screen',
    (
      tester,
    ) async {
      final app = await pumpApp(tester);
      final playback = app.playback;
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();

      final mini = find.byType(MiniPlayer);
      final onPodcastScreen = tester.getSize(mini);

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

      await tester.binding.handlePopRoute();
      // Not pumpAndSettle: on the grid, the bars of the podcast playing move.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(
        tester.getSize(find.byType(MiniPlayer)),
        onPodcastScreen,
      );
      // As the bar at the bottom of the other app.
      expect(onPodcastScreen.height, bottomBarHeight);
    },
  );

  testWidgets(
    'sleep timer from the full player',
    (tester) async {
      final app = await pumpApp(tester);
      final playback = app.playback;
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
      await tester.episode('Null safety deep dive').openPlayer();

      final timer = find.byTooltip('Sleep timer');
      await tester.ensureVisible(timer);
      await tester.tap(timer);
      await settle(tester);
      expect(find.text('5 minutes'), findsOneWidget);
      expect(find.text('10 minutes'), findsOneWidget);
      await tester.tap(find.text('15 minutes'));
      await settle(tester);
      // [settle] takes 2 seconds.
      expect(find.text('14:58'), findsOneWidget);
      // The moon alone, at its full size: no ring around it.
      final moon = find.descendant(matching: find.byType(Icon), of: timer);
      expect(
        tester.widget<Icon>(moon).icon,
        Icons.bedtime,
      );
      expect(
        tester.getSize(moon),
        const Size.square(24),
      );
      expect(
        find.descendant(
          matching: find.byType(ProgressRing),
          of: timer,
        ),
        findsNothing,
      );

      // It goes down, in pause too.
      await playback.pause();
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      expect(find.text('14:48'), findsOneWidget);

      await tester.tap(timer);
      await settle(tester);
      await tester.tap(find.text('End of episode').last);
      await settle(tester);
      expect(
        app.sleepTimer.value,
        isA<SleepAtEndOfEpisode>(),
      );

      await tester.tap(timer);
      await settle(tester);
      await tester.tap(find.text('Turn off'));
      await settle(tester);
      expect(app.sleepTimer.value, isNull);
      expect(find.text('Sleep'), findsOneWidget);
      expect(
        tester.widget<Icon>(moon).icon,
        Icons.bedtime_outlined,
      );
    },
  );

  testWidgets(
    'the actions of the full player have one ink shape',
    (
      tester,
    ) async {
      await pumpApp(tester);
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
      await tester.episode('Null safety deep dive').openPlayer();

      // Menus (speed, boost, sleep) and plain taps (Up next, Cast) alike.
      final actions = find.byType(LabelledIcon);
      expect(actions, findsAtLeast(4));
      for (final action in actions.evaluate()) {
        final ink = find
            .ancestor(
              matching: find.byType(InkWell),
              of: find.byWidget(action.widget),
            )
            .first;
        expect(
          tester.widget<InkWell>(ink).borderRadius,
          LabelledIcon.inkRadius,
          reason: (action.widget as LabelledIcon).label,
        );
      }
    },
  );

  for (final size in [const Size(412, 915), const Size(915, 412)]) {
    testWidgets(
      'the inks of the actions do not touch, at $size',
      (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpApp(tester);
        await openDartWeekly(tester);
        await tester.episode('Null safety deep dive').tap();
        // The compact player of this size: the bar, or the column on its side.
        final compact = size.width > size.height ? SidePlayer : MiniPlayer;
        await tester.tap(
          find.descendant(
            matching: find.text('Dart Weekly'),
            of: find.byType(compact),
          ),
        );
        await settle(tester);

        final actions = find
            .descendant(
              matching: find.byType(LabelledIcon),
              of: find.byType(PlayerScreen),
            )
            .evaluate()
            .toList();
        expect(
          actions,
          hasLength(greaterThanOrEqualTo(4)),
        );
        final inks = [
          for (final action in actions) tester.getRect(find.byWidget(action.widget)),
        ]..sort((a, b) => a.left.compareTo(b.left));
        // The row gets smaller when it does not fit: the test font is wide.
        final scale = inks.first.width / (actions.first.renderObject as RenderBox).size.width;
        for (var i = 1; i < inks.length; i++) {
          expect(
            inks[i].left - inks[i - 1].right,
            greaterThanOrEqualTo(LabelledIcon.gap * scale - 0.01),
          );
        }
      },
    );
  }

  testWidgets(
    'tapping a queued episode plays it, current goes first',
    (
      tester,
    ) async {
      final app = await pumpApp(tester);
      final playback = app.playback;
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
      await playback.addToQueue(
        PodcastEpisode(
          dartPodcast,
          olderEpisode,
        ),
      );

      await tester.episode('Null safety deep dive').openPlayer();
      await tester.ensureVisible(find.text('Up next (1)'));
      await tester.tap(find.text('Up next (1)'));
      await settle(tester);

      // The row plays it now (there's no separate play button).
      await tester.tap(
        find
            .descendant(
              matching: find.text('Records and patterns'),
              of: find.byType(ReorderableListView),
            )
            .last,
      );
      await settle(tester);

      expect(playback.calls.last, 'playFromQueue 0');
      expect(
        playback.nowPlaying.value?.episode,
        olderEpisode,
      );
      expect(
        playback.upNext.value.map((i) => i.episode),
        [nullSafetyEpisode],
      );
    },
  );

  testWidgets(
    'Play next: the artwork flies to the mini player',
    (
      tester,
    ) async {
      await pumpApp(tester);
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();

      await tester.episode('Records and patterns').openMenu();
      await tester.tap(find.text('Play next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final flight = find.byKey(const ValueKey('queue-flight'));
      expect(flight, findsOneWidget);

      await settle(tester);
      expect(flight, findsNothing);
    },
  );

  testWidgets(
    'the player empties: its episode goes down out of the bar',
    (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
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
    'the player empties: the player and Up next close',
    (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
      await tester.tap(find.byType(MiniPlayer));
      await settle(tester);
      await tester.tap(find.byType(QueueButton));
      await settle(tester);
      expect(find.byType(QueueScreen), findsOneWidget);

      app.playback.nowPlaying.value = null;
      // While it goes down, the player still shows its episode.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        find.descendant(
          matching: find.text('Null safety deep dive'),
          of: find.byType(PlayerScreen),
        ),
        findsWidgets,
      );
      await settle(tester);
      expect(find.byType(QueueScreen), findsNothing);
      expect(find.byType(PlayerScreen), findsNothing);
      expect(
        find.descendant(
          matching: find.text('Nothing playing'),
          of: find.byType(MiniPlayer),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the player empties as it closes: the page under it stays',
    (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
      await tester.tap(find.byType(MiniPlayer));
      await settle(tester);
      expect(
        find.byType(PlayerScreen),
        findsOneWidget,
      );

      // Back starts the close; the episode ends during it.
      await tester.binding.handlePopRoute();
      await tester.pump();
      app.playback.nowPlaying.value = null;
      await settle(tester);
      expect(find.byType(PlayerScreen), findsNothing);
      expect(
        find.byType(PodcastScreen),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the player empties under a menu: the player closes too',
    (
      tester,
    ) async {
      final app = await pumpApp(tester);
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
      await tester.tap(find.byType(MiniPlayer));
      await settle(tester);
      final timer = find.byTooltip('Sleep timer');
      await tester.ensureVisible(timer);
      await tester.tap(timer);
      await settle(tester);
      expect(find.text('5 minutes'), findsOneWidget);

      app.playback.nowPlaying.value = null;
      await settle(tester);
      expect(find.text('5 minutes'), findsNothing);
      expect(find.byType(PlayerScreen), findsNothing);
    },
  );

  group(
    'sheets and mini player',
    () {
      testWidgets(
        'the mini player is always there, idle without an episode',
        (
          tester,
        ) async {
          await pumpApp(tester);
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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();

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
          final app = await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
          await settle(tester);
          final podcast = Theme.of(tester.element(find.byType(ProgressOutline).last)).colorScheme;
          final screen = Theme.of(tester.element(find.byType(PodcastScreen))).colorScheme;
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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();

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
          final app = await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();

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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();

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
          await pumpApp(tester);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();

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
          final app = await pumpApp(tester);
          final playback = app.playback;
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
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
    },
  );
}
