/// The compact player beside an empty page, for the tests of the players.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/player/player_frame.dart';
import 'package:podkast/src/ui/progress_outline.dart';

import 'app_harness.dart';
import 'fakes.dart';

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

/// "Null safety deep dive", of Dart Weekly, in the player.
Future<void> playNullSafety(WidgetTester tester, TestApp app) async {
  await app.playback.playEpisode(PodcastEpisode(dartPodcast, nullSafetyEpisode));
  await settle(tester);
}

/// The compact player beside the text "Page"; with [playing], [playNullSafety] comes first.
Future<TestApp> pumpPlayer(WidgetTester tester, {bool playing = true}) async {
  final app = await pumpApp(
    tester,
    app: screenAlone(
      PlayerFrame(
        builder: (context, bottomBar) => Scaffold(
          body: const Center(child: Text('Page')),
          bottomNavigationBar: bottomBar,
        ),
      ),
    ),
  );
  if (playing) await playNullSafety(tester, app);
  return app;
}
