/// Playing on a Google Cast speaker.
library;

import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/podcast/episode_tile.dart';
import 'package:podkast/src/ui/podcast_tile_marks.dart';
import 'package:podkast/src/ui/progress_outline.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('Google Cast', () {
    Future<void> openPlayer(WidgetTester tester, String title) async {
      await tester.tap(
        find.descendant(
          matching: find.text(title),
          of: find.byType(MiniPlayer),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PlayerScreen), findsOneWidget);
    }

    testWidgets('the player closes while the discovery starts: it stops', (
      tester,
    ) async {
      final start = Completer<void>();
      final caster = FakeCaster()..discoveryStart = start;
      await pumpApp(tester, caster: caster);
      await openDartWeekly(tester);
      await tester.tap(find.text('Null safety deep dive'));
      await tester.pumpAndSettle();
      await openPlayer(tester, 'Null safety deep dive');
      await tester.tap(find.byTooltip('Cast'));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(PlayerScreen), findsNothing);

      start.complete();
      await tester.pumpAndSettle();

      expect(caster.calls, ['startDiscovery', 'stopDiscovery']);
    });

    testWidgets('casts to a speaker, controls it there, then hands back', (
      tester,
    ) async {
      final caster = FakeCaster();
      final app = await pumpApp(tester, caster: caster);
      final playback = app.playback;
      await openDartWeekly(tester);
      await tester.tap(find.text('Null safety deep dive'));
      await tester.pumpAndSettle();
      await openPlayer(tester, 'Null safety deep dive');
      await tester.tap(find.byTooltip('Forward 10 seconds').last);
      await tester.pump();

      await tester.tap(find.byTooltip('Cast'));
      await tester.pumpAndSettle();
      expect(find.text('Play on'), findsOneWidget);
      await tester.tap(find.text('Kitchen'));
      await tester.pumpAndSettle();
      expect(caster.calls, [
        'startDiscovery',
        'stopDiscovery',
        'cast Kitchen 10',
      ]);
      expect(playback.calls.last, 'pause');
      expect(find.byIcon(Icons.cast_connected), findsOneWidget);
      expect(find.text('On Kitchen'), findsOneWidget);
      // The controls drive the speaker, not the phone.
      final phoneCalls = playback.calls.length;
      await tester.tap(find.byTooltip('Pause').last);
      await tester.pump();
      await tester.tap(find.byTooltip('Forward 10 seconds').last);
      await tester.pump();
      expect(caster.calls.sublist(3), ['pause', 'seekTo 20']);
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
    });

    testWidgets('the speaker plays: the artwork, the row and the grid say so', (
      tester,
    ) async {
      final caster = FakeCaster();
      final app = await pumpApp(tester, caster: caster);
      await openDartWeekly(tester);
      await tester.tap(find.text('Null safety deep dive'));
      await tester.pumpAndSettle();
      await openPlayer(tester, 'Null safety deep dive');
      await tester.tap(find.byTooltip('Cast'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kitchen'));
      await tester.pumpAndSettle();
      final artwork = find.descendant(
        matching: find.byType(AnimatedScale),
        of: find.byType(PlayerScreen),
      );
      expect(tester.widget<AnimatedScale>(artwork.first).scale, 1);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final row = find.ancestor(
        matching: find.byType(EpisodeTile),
        of: find.text('Null safety deep dive'),
      );
      expect(
        find.descendant(matching: find.byTooltip('Pause'), of: row),
        findsOneWidget,
      );
      // The row pauses the speaker, not the phone.
      final phoneCalls = app.playback.calls.length;
      await tester.tap(
        find.descendant(matching: find.byTooltip('Pause'), of: row),
      );
      await tester.pumpAndSettle();
      expect(caster.calls.last, 'pause');
      expect(app.playback.calls, hasLength(phoneCalls));
      expect(
        find.descendant(matching: find.byTooltip('Pause'), of: row),
        findsNothing,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      bool marked() => tester
          .widgetList<NowPlayingMark>(find.byType(NowPlayingMark))
          .any((mark) => mark.playing);
      expect(marked(), isFalse);
      await caster.play();
      await tester.pump();
      expect(marked(), isTrue);
    });

    testWidgets('a failed cast says so and keeps playing on the phone', (
      tester,
    ) async {
      final caster = FakeCaster()..failNextCast = true;
      final app = await pumpApp(tester, caster: caster);
      final playback = app.playback;
      await openDartWeekly(tester);
      await tester.tap(find.text('Null safety deep dive'));
      await tester.pumpAndSettle();
      await openPlayer(tester, 'Null safety deep dive');

      await tester.tap(find.byTooltip('Cast'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kitchen'));
      await tester.pumpAndSettle();
      // On the player and the screen behind it.
      expect(find.text('Can\u2019t play on Kitchen'), findsWidgets);
      expect(caster.isCasting, isFalse);
      expect(playback.calls.sublist(playback.calls.length - 2), [
        'pause',
        'play',
      ]);
      expect(find.byIcon(Icons.cast), findsOneWidget);
    });

    testWidgets('Cast is greyed out for an episode stored on the phone', (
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
      await tester.tap(find.text('Old episode 2'));
      await tester.pumpAndSettle();
      await openPlayer(tester, 'Old episode 2');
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
      await tester.tap(find.byIcon(Icons.cast), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(caster.calls, isEmpty);
    });
  });
}
