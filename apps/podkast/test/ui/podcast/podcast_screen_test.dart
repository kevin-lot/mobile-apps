import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/listening_history.dart';
import 'package:podkast/src/ui/podcast/podcast_screen.dart';

import '../../support/app_harness.dart';
import '../../support/episode_on_screen.dart';
import '../../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// The page of Dart Weekly, subscribed.
  Future<TestApp> pumpPage(
    WidgetTester tester, {
    Future<void> Function(ListeningHistory history)? seedProgress,
  }) {
    return pumpApp(
      tester,
      app: screenAlone(PodcastScreen(podcast: dartPodcast)),
      seedProgress: seedProgress,
      subscribed: [dartPodcast],
    );
  }

  testWidgets(
    'an episode hidden as played leaves the selection',
    (
      tester,
    ) async {
      await pumpPage(
        tester,
        seedProgress: (history) => history.markPlayed(
          PodcastEpisode(
            dartPodcast,
            olderEpisode,
          ),
        ),
      );
      await tester.episode('Records and patterns').longPress();
      await tester.episode('Null safety deep dive').tap();
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(find.text('Hide played'));
      await settle(tester);

      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.byTooltip('Mark as played'));
      await settle(tester);
      expect(
        find.text('1 episode marked as played'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'played episodes can be hidden, and shown again',
    (
      tester,
    ) async {
      final app = await pumpPage(tester);
      final playback = app.playback;
      // With nothing played, the button is there but off.
      final strip = find.bySemanticsLabel(RegExp('episodes played'));
      final top = tester.getTopLeft(strip).dy;
      await tester.tap(find.text('Hide played'));
      await settle(tester);
      expect(
        find.text('Records and patterns'),
        findsOneWidget,
      );
      expect(find.text('Hide played'), findsOneWidget);
      await playback.history.markPlayed(
        PodcastEpisode(
          dartPodcast,
          olderEpisode,
        ),
      );
      await settle(tester);
      // The summary does not move when the button turns on.
      expect(tester.getTopLeft(strip).dy, top);

      // Next to played / total in the summary.
      await tester.tap(find.text('Hide played'));
      await settle(tester);
      expect(
        find.text('Records and patterns'),
        findsNothing,
      );
      expect(
        find.text('Null safety deep dive'),
        findsOneWidget,
      );

      await tester.tap(find.text('Show played'));
      await settle(tester);
      expect(
        find.text('Records and patterns'),
        findsOneWidget,
      );
      expect(find.text('Hide played'), findsOneWidget);
    },
  );

  testWidgets(
    'every episode played and hidden: a link shows them',
    (
      tester,
    ) async {
      final app = await pumpPage(tester);
      for (final episode in [nullSafetyEpisode, olderEpisode]) {
        await app.playback.history.markPlayed(PodcastEpisode(dartPodcast, episode));
      }
      await settle(tester);
      await tester.tap(find.text('Hide played'));
      await settle(tester);
      expect(
        find.text('Records and patterns'),
        findsNothing,
      );
      expect(
        find.text('Every episode is played.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Show 2 played'));
      await settle(tester);
      expect(
        find.text('Every episode is played.'),
        findsNothing,
      );
      expect(
        find.text('Records and patterns'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a selected row paints its own background, to stretch with '
    'the list',
    (tester) async {
      await pumpPage(tester);
      await tester.episode('Records and patterns').longPress();
      // Selecting: a check in place of the play button and the menu.
      expect(find.byTooltip('More'), findsNothing);
      expect(
        tester.episode('Records and patterns').inRow(find.byIcon(Icons.check_circle)),
        findsOneWidget,
      );

      // The nearest Material, where a ListTile paints its background: the
      // row's own, not the page's under the list.
      final surface = tester.widget<Material>(
        find
            .ancestor(
              matching: find.byType(Material),
              of: tester.episode('Records and patterns').inRow(find.byType(ListTile)),
            )
            .first,
      );
      expect(surface.type, MaterialType.transparency);
      expect(
        find.descendant(
          matching: find.byWidget(surface),
          of: find.byType(SliverList),
        ),
        findsOneWidget,
      );
    },
  );
}
