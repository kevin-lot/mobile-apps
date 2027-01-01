/// The full player: its controls, its menus, and how it closes.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/sleep_timer.dart';
import 'package:podkast/src/ui/artwork.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/player/player_actions.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/player/queue_screen.dart';
import 'package:podkast/src/ui/player/side_player.dart';
import 'package:podkast/src/ui/progress_play_button.dart';

import '../../support/app_harness.dart';
import '../../support/episode_on_screen.dart';
import '../../support/fakes.dart';
import '../../support/player_on_page.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'full player seeks, skips and changes speed',
    (tester) async {
      final app = await pumpPlayer(tester);
      final playback = app.playback;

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
      final app = await pumpPlayer(tester);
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

  testWidgets(
    'the artwork rests in pause; the thumb glides on +10 s',
    (
      tester,
    ) async {
      await pumpPlayer(tester);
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
    'sleep timer from the full player',
    (tester) async {
      final app = await pumpPlayer(tester);
      final playback = app.playback;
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
      await pumpPlayer(tester);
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
        await pumpPlayer(tester);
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
      final app = await pumpPlayer(tester);
      final playback = app.playback;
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
    'the player empties: the player and Up next close',
    (
      tester,
    ) async {
      final app = await pumpPlayer(tester);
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
      final app = await pumpPlayer(tester);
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
        find.text('Page'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the player empties under a menu: the player closes too',
    (
      tester,
    ) async {
      final app = await pumpPlayer(tester);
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
}
