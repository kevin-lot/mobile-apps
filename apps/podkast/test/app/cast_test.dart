/// Playing on a Google Cast speaker.
library;

import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/podcast_tile_marks.dart';
import 'package:podkast/src/ui/progress_outline.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group(
    'Google Cast',
    () {
      testWidgets(
        'the player closes while the discovery starts: it stops',
        (
          tester,
        ) async {
          final start = Completer<void>();
          final caster = FakeCaster()..discoveryStart = start;
          await pumpApp(tester, caster: caster);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
          await tester.episode('Null safety deep dive').openPlayer();
          await tester.tap(find.byTooltip('Cast'));
          await tester.pump();
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.byType(PlayerScreen), findsNothing);

          start.complete();
          await tester.pumpAndSettle();

          expect(
            caster.calls,
            ['startDiscovery', 'stopDiscovery'],
          );
        },
      );

      testWidgets(
        'casts to a speaker, controls it there, then hands back',
        (
          tester,
        ) async {
          final caster = FakeCaster();
          final app = await pumpApp(tester, caster: caster);
          final playback = app.playback;
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
          await tester.episode('Null safety deep dive').openPlayer();
          await tester.tap(find.byTooltip('Forward 10 seconds').last);
          await tester.pump();

          await tester.tap(find.byTooltip('Cast'));
          await tester.pumpAndSettle();
          expect(find.text('Play on'), findsOneWidget);
          await tester.tap(find.text('Kitchen'));
          await tester.pumpAndSettle();
          expect(
            caster.calls,
            [
              'startDiscovery',
              'stopDiscovery',
              'cast Kitchen 10',
              'play',
            ],
          );
          expect(playback.calls.last, 'pause');
          expect(
            find.byIcon(Icons.cast_connected),
            findsOneWidget,
          );
          expect(find.text('On Kitchen'), findsOneWidget);
          // The controls drive the speaker, not the phone.
          final phoneCalls = playback.calls.length;
          await tester.tap(find.byTooltip('Pause').last);
          await tester.pump();
          await tester.tap(find.byTooltip('Forward 10 seconds').last);
          await tester.pump();
          expect(
            caster.calls.sublist(4),
            ['pause', 'seekTo 20'],
          );
          expect(playback.calls.length, phoneCalls);
          expect(find.text('0:20'), findsOneWidget);
          // The outline follows the speaker: 20 s of its 42 minutes.
          expect(
            tester
                .widget<ProgressOutline>(
                  find.descendant(
                    matching: find.byType(ProgressOutline),
                    of: find.byType(PlayerScreen),
                  ),
                )
                .fraction,
            20 / (42 * 60),
          );

          // Stop casting: the phone resumes where the speaker was.
          await tester.tap(find.byIcon(Icons.cast_connected));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Stop casting'));
          await tester.pumpAndSettle();
          expect(caster.calls.last, 'stopCasting');
          expect(playback.calls.last, 'seek 20');
          expect(find.byIcon(Icons.cast), findsOneWidget);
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

      testWidgets(
        'the seek bar and a tap on the artwork drive the speaker',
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
          final phoneCalls = app.playback.calls.length;

          // The middle of the 42 minutes.
          await tester.tap(find.byType(Slider));
          await tester.pumpAndSettle();
          expect(caster.calls.last, startsWith('seekTo '));
          expect(
            caster.position.inSeconds,
            closeTo(21 * 60, 60),
          );
          // The speaker does not tell what it has in memory.
          expect(
            tester.widget<Slider>(find.byType(Slider)).secondaryTrackValue,
            isNull,
          );

          final artwork = find.descendant(
            matching: find.byType(ProgressOutline),
            of: find.byType(PlayerScreen),
          );
          // A corner: the buttons are in the middle.
          final corner = tester.getTopLeft(artwork) + const Offset(40, 40);
          await tester.tapAt(corner);
          await tester.pumpAndSettle();
          expect(caster.calls.last, 'pause');
          await tester.tapAt(corner);
          await tester.pumpAndSettle();
          expect(caster.calls.last, 'play');
          expect(
            app.playback.calls,
            hasLength(phoneCalls),
          );
        },
      );

      testWidgets(
        'while it connects: a spinner, at the position of the phone',
        (
          tester,
        ) async {
          final connection = Completer<void>();
          final caster = FakeCaster()..loading = connection;
          await pumpApp(tester, caster: caster);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
          await tester.episode('Null safety deep dive').openPlayer();
          await tester.tap(find.byTooltip('Forward 10 seconds').last);
          await tester.pump();
          final player = find.byType(PlayerScreen);
          Finder inPlayer(Finder finder) {
            return find.descendant(matching: finder, of: player);
          }

          await tester.tap(find.byTooltip('Cast'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Kitchen'));
          await settle(tester); // Not pumpAndSettle: the spinner turns.
          expect(
            inPlayer(find.byType(CircularProgressIndicator)),
            findsOneWidget,
          );
          expect(
            inPlayer(find.byTooltip('Pause')),
            findsNothing,
          );
          expect(
            inPlayer(find.text('0:10')),
            findsOneWidget,
          );

          connection.complete();
          await tester.pumpAndSettle();
          expect(
            inPlayer(find.byType(CircularProgressIndicator)),
            findsNothing,
          );
          expect(
            inPlayer(find.byTooltip('Pause')),
            findsOneWidget,
          );
          expect(
            inPlayer(find.text('0:10')),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'a skip while it connects: the speaker goes there',
        (
          tester,
        ) async {
          final connection = Completer<void>();
          final caster = FakeCaster()..loading = connection;
          await pumpApp(tester, caster: caster);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
          await tester.episode('Null safety deep dive').openPlayer();
          await tester.tap(find.byTooltip('Cast'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Kitchen'));
          await settle(tester); // Not pumpAndSettle: the spinner turns.

          await tester.tap(find.byTooltip('Forward 10 seconds').last);
          await tester.pump();
          connection.complete();
          await tester.pumpAndSettle();

          expect(
            caster.position,
            const Duration(seconds: 10),
          );
          expect(
            find.descendant(
              matching: find.text('0:10'),
              of: find.byType(PlayerScreen),
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'another episode starts while it connects: it alone plays',
        (
          tester,
        ) async {
          final connection = Completer<void>();
          final caster = FakeCaster()..loading = connection;
          final app = await pumpApp(tester, caster: caster);
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
          await tester.episode('Null safety deep dive').openPlayer();
          await tester.tap(find.byTooltip('Cast'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Kitchen'));
          await settle(tester); // Not pumpAndSettle: the spinner turns.

          final other = PodcastEpisode(dartPodcast, olderEpisode);
          await app.playback.playEpisode(other);
          connection.complete();
          final load = caster.loading = Completer<void>();
          await settle(tester);
          expect(caster.calls, isNot(contains('play')));

          load.complete();
          await settle(tester);
          expect(caster.item, other);
          expect(
            caster.calls.where((call) => call == 'play'),
            hasLength(1),
          );
        },
      );

      testWidgets(
        'a failed cast says so and keeps playing on the phone',
        (
          tester,
        ) async {
          final caster = FakeCaster()..failNextCast = true;
          final app = await pumpApp(tester, caster: caster);
          final playback = app.playback;
          await openDartWeekly(tester);
          await tester.episode('Null safety deep dive').tap();
          await tester.episode('Null safety deep dive').openPlayer();

          await tester.tap(find.byTooltip('Cast'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Kitchen'));
          await tester.pumpAndSettle();
          // On the player and the screen behind it.
          expect(
            find.text('Can\u2019t play on Kitchen'),
            findsWidgets,
          );
          expect(caster.isCasting, isFalse);
          expect(
            playback.calls.sublist(playback.calls.length - 2),
            [
              'pause',
              'play',
            ],
          );
          expect(find.byIcon(Icons.cast), findsOneWidget);
        },
      );

      testWidgets(
        'Cast is greyed out for an episode stored on the phone',
        (
          tester,
        ) async {
          final caster = FakeCaster();
          await pumpApp(
            tester,
            caster: caster,
            library: (db) => fakeLibrary(
              db: db,
              scanner: FakeScanner(shows: [localShow]),
            ),
          );
          await tester.tap(find.text('Archive Talk').first);
          await tester.pumpAndSettle();
          await tester.episode('Old episode 2').tap();
          await tester.episode('Old episode 2').openPlayer();
          expect(
            find.byTooltip('Can\u2019t cast an episode stored on this phone'),
            findsOneWidget,
          );

          final cast = tester.widget<InkWell>(
            find
                .ancestor(
                  matching: find.byType(InkWell),
                  of: find.byIcon(Icons.cast),
                )
                .first,
          );
          expect(cast.onTap, isNull);
          await tester.tap(
            find.byIcon(Icons.cast),
            warnIfMissed: false,
          );
          await tester.pumpAndSettle();
          expect(caster.calls, isEmpty);
        },
      );
    },
  );
}
