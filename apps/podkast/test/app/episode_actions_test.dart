/// What an action on an episode changes on the other screens.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/player/queue_screen.dart';
import 'package:podkast/src/ui/player/side_player.dart';
import 'package:podkast/src/ui/podcast_tile_marks.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'the players take the colours of the podcast playing',
    (
      tester,
    ) async {
      await pumpApp(tester);
      ColorScheme miniColors() {
        return Theme.of(tester.element(find.byType(MiniPlayer))).colorScheme;
      }

      final appColors = miniColors();

      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();

      expect(
        miniColors().primary,
        isNot(appColors.primary),
      );
      await tester.episode('Null safety deep dive').openPlayer();
      expect(
        Theme.of(tester.element(find.byType(PlayerScreen))).colorScheme.primary,
        miniColors().primary,
      );
    },
  );

  testWidgets(
    'an episode put in the queue from its menu shows in Up next',
    (
      tester,
    ) async {
      final app = await pumpApp(tester);
      final playback = app.playback;
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();

      await tester.episode('Records and patterns').pickFromMenu('Play next');
      expect(playback.calls.last, 'playNext 0');
      expect(playback.upNext.value, hasLength(1));

      // Full player → Up next.
      await tester.episode('Null safety deep dive').openPlayer();
      await tester.ensureVisible(find.text('Up next (1)'));
      await tester.tap(find.text('Up next (1)'));
      await settle(tester);
      expect(find.byType(QueueScreen), findsOneWidget);
      // The queue is a sheet: the episode list stays behind it.
      Finder inQueue(Finder f) {
        return find.descendant(
          matching: f,
          of: find.byType(QueueScreen),
        );
      }

      expect(
        inQueue(find.text('Records and patterns')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the same compact player on each screen, in portrait and in landscape',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester);
      final mini = find.byType(MiniPlayer);
      final side = find.byType(SidePlayer);

      /// The place of the compact player of each dock, on the screen of now.
      Future<List<Rect>> places() async {
        final found = <Rect>[];
        for (final (size, shown, hidden) in [
          (const Size(900, 400), side, mini),
          (const Size(400, 900), mini, side),
        ]) {
          tester.view.physicalSize = size;
          await settle(tester);
          expect(hidden, findsNothing);
          found.add(tester.getRect(shown));
        }
        return found;
      }

      final empty = await places();
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
      expect(await places(), empty);

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(await places(), empty);
      expect(
        find.descendant(
          matching: find.text('Null safety deep dive'),
          of: mini,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the speaker plays: the artwork, the row and the grid say so',
    (
      tester,
    ) async {
      final caster = FakeCaster();
      final app = await pumpApp(tester, caster: caster);
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
      await tester.episode('Null safety deep dive').openPlayer();
      await tester.tap(find.byTooltip('Cast'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kitchen'));
      await tester.pumpAndSettle();
      final artwork = find.descendant(
        matching: find.byType(AnimatedScale),
        of: find.byType(PlayerScreen),
      );
      expect(
        tester.widget<AnimatedScale>(artwork.first).scale,
        1,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final pause = tester.episode('Null safety deep dive').inRow(find.byTooltip('Pause'));
      expect(pause, findsOneWidget);
      // The row pauses the speaker, not the phone.
      final phoneCalls = app.playback.calls.length;
      await tester.tap(pause);
      await tester.pumpAndSettle();
      expect(caster.calls.last, 'pause');
      expect(
        app.playback.calls,
        hasLength(phoneCalls),
      );
      expect(pause, findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      bool marked() {
        return tester.widgetList<NowPlayingMark>(find.byType(NowPlayingMark)).any((mark) => mark.playing);
      }

      expect(marked(), isFalse);
      await caster.play();
      await tester.pump();
      expect(marked(), isTrue);
    },
  );
}
