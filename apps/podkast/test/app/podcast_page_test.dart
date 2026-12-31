/// A podcast's page: summary, rating, episodes and their progress.
library;

import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/listening_history.dart';
import 'package:podkast/src/ratings/apple_ratings.dart';
import 'package:podkast/src/ui/formatting.dart';
import 'package:podkast/src/ui/podcast/episode_tile.dart' show playedOpacity;
import 'package:podkast/src/ui/texts.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  for (final scale in const [1.5, 2.0]) {
    testWidgets(
      'font at $scale×: the empty library and a podcast page fit '
      'a phone',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester);
        expect(
          find.textContaining('No podcasts yet.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await openDartWeekly(tester);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'podcast page sums up the listening',
    (tester) async {
      final app = await pumpApp(
        tester,
        seedProgress: (history) => history.markPlayed(
          PodcastEpisode(
            dartPodcast,
            olderEpisode,
          ),
        ),
      );
      final playback = app.playback;
      final history = playback.history;
      await openDartWeekly(tester);
      expect(
        find.textContaining('/ 2 played'),
        findsOneWidget,
      );
      expect(find.textContaining('%'), findsNothing); // The ratio says it.
      expect(find.text('42 min left'), findsOneWidget);
      expect(find.text('Since 2026'), findsOneWidget);

      // Live: finishing the other one.
      await history.markPlayed(
        PodcastEpisode(
          dartPodcast,
          nullSafetyEpisode,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('All 2 played'),
        findsOneWidget,
      );
      expect(
        find.textContaining('left'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'an episode of another feed, with the same guid, plays: no row '
    'is the one in the player',
    (tester) async {
      final app = await pumpApp(tester);
      await openDartWeekly(tester);
      final episode = tester.episode(olderEpisode.title);

      final other = Podcast(
        feedUrl: FeedUrl(Uri.parse('https://example.com/other')),
        title: 'Other',
      );
      app.playback.nowPlaying.value = PodcastEpisode(other, olderEpisode);
      await tester.pumpAndSettle();
      expect(episode.isHighlighted, isFalse);
      await episode.openMenu();
      expect(find.text('Play next'), findsOneWidget);
      await tester.tapAt(Offset.zero); // Closes the menu.
      await tester.pumpAndSettle();

      app.playback.nowPlaying.value = PodcastEpisode(dartPodcast, olderEpisode);
      await tester.pumpAndSettle();
      expect(episode.isHighlighted, isTrue);
      await episode.openMenu();
      expect(find.text('Play next'), findsNothing);
    },
  );

  testWidgets(
    "podcast page shows the feed's and the audio's servers",
    (
      tester,
    ) async {
      await pumpApp(tester);
      await openDartWeekly(tester);
      expect(
        find.text('Feed: example.com'),
        findsOneWidget,
      );
      expect(
        find.text('Audio: example.com'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'podcast page shows its Apple rating',
    (tester) async {
      await pumpApp(
        tester,
        ratingSource: FakeRatingSource({
          ItunesId(77): const AppleRating(average: 4.62, count: 1546),
        }),
      );
      await openDartWeekly(tester, subscribe: false);
      expect(find.text('4.6 (1.5K)'), findsOneWidget);
      expect(
        find.byTooltip('Apple Podcasts rating (France)'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'no rating line when Apple has none',
    (tester) async {
      await pumpApp(tester);
      await openDartWeekly(tester, subscribe: false);
      expect(find.byIcon(Icons.star), findsNothing);
    },
  );

  testWidgets(
    'episode list shows saved progress',
    (tester) async {
      final history = ListeningHistory(InMemoryProgressStore());
      await history.record(
        PodcastEpisode(dartPodcast, nullSafetyEpisode),
        position: const Duration(minutes: 30),
      );
      await pumpApp(tester, history: history);
      await openDartWeekly(tester);

      expect(
        find.text('20 Nov 2026 · 12 min left'),
        findsOneWidget,
      );
      expect(find.byTooltip('Resume'), findsOneWidget);
      // The play button is a pie, filled to the listened share.
      expect(
        tester.episode('Null safety deep dive').progressIcon.fraction,
        closeTo(30 / 42, 0.001),
      );
      expect(
        tester.episode('Null safety deep dive').progressIcon.icon,
        Icons.play_arrow,
      );
      expect(
        tester.episode('Records and patterns').progressIcon.fraction,
        0,
      );
      // No more thin bar under the text.
      expect(
        find.byType(LinearProgressIndicator),
        findsNothing,
      );

      // Finishing it (e.g. from the player) updates the list live.
      await history.record(
        PodcastEpisode(dartPodcast, nullSafetyEpisode),
        completed: true,
        position: const Duration(minutes: 42),
      );
      await tester.pump();
      expect(
        find.text('20 Nov 2026 · Played'),
        findsOneWidget,
      );
      // The whole played row fades (text and buttons), not just the title.
      final faded = find.ancestor(
        matching: find.byType(Opacity),
        of: find.text('Null safety deep dive'),
      );
      expect(
        tester.widget<Opacity>(faded.first).opacity,
        playedOpacity,
      );
      expect(
        find.descendant(
          matching: find.byTooltip('More'),
          of: faded.first,
        ),
        findsOneWidget,
      );
      expect(
        find.ancestor(
          matching: find.byType(Opacity),
          of: find.text('Records and patterns'),
        ),
        findsNothing,
      );
      expect(
        tester.episode('Null safety deep dive').progressIcon.fraction,
        1,
      );
      expect(
        tester.episode('Null safety deep dive').progressIcon.icon,
        Icons.check,
      );
    },
  );

  testWidgets(
    'the ring follows the saved progress',
    (tester) async {
      final history = ListeningHistory(InMemoryProgressStore());
      await pumpApp(tester, history: history);
      await openDartWeekly(tester);

      final episode = tester.episode('Null safety deep dive');
      expect(episode.progressIcon.fraction, 0);

      // What the player saves at start, then every 5 s.
      await history.record(
        PodcastEpisode(dartPodcast, nullSafetyEpisode),
        position: const Duration(minutes: 21),
      );
      await tester.pump();
      expect(
        episode.progressIcon.fraction,
        closeTo(0.5, 0.001),
      );
    },
  );

  testWidgets(
    'episode list prefers the duration measured by the player',
    (
      tester,
    ) async {
      final history = ListeningHistory(InMemoryProgressStore());
      // Barely started: not "in progress", but the real length is known.
      await history.record(
        PodcastEpisode(dartPodcast, nullSafetyEpisode),
        duration: const Duration(minutes: 50),
        position: const Duration(seconds: 2),
      );
      await pumpApp(tester, history: history);
      await openDartWeekly(tester);

      expect(
        find.text('20 Nov 2026 · 50 min'),
        findsOneWidget,
      );
    },
  );

  group(
    'podcast page',
    () {
      testWidgets(
        'read-only from Find podcasts, full from the podcast list',
        (
          tester,
        ) async {
          final app = await pumpApp(tester);
          final playback = app.playback;
          await openFindPodcasts(tester);
          // No subscribe button in the results: subscribing is on the page.
          expect(
            find.byTooltip('Subscribe'),
            findsNothing,
          );

          await tester.tap(find.text('Trending Show'));
          await tester.pumpAndSettle();
          const hint = 'Subscribe, then open it from your podcasts to play or download episodes.';
          // Opened from Find podcasts: episodes are for information only...
          expect(find.text(hint), findsOneWidget);
          expect(find.byTooltip('Play'), findsNothing);
          expect(find.byTooltip('More'), findsNothing);
          // Nothing gets played here: no button of played that stays off.
          expect(find.text('Hide played'), findsNothing);
          await tester.episode('Null safety deep dive').tap();
          expect(playback.calls, isEmpty);

          // ...even once subscribed.
          await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
          await tester.pumpAndSettle();
          expect(app.subscriptions.podcasts, hasLength(1));
          expect(find.byTooltip('Play'), findsNothing);
          expect(find.text(hint), findsOneWidget);

          // Opened from On air: every action.
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await tester.tap(find.text('Dart Weekly').first);
          await tester.pumpAndSettle();
          expect(find.text(hint), findsNothing);
          expect(find.byTooltip('Play'), findsNWidgets(2));
          expect(find.byTooltip('More'), findsNWidgets(2));
          // A whole podcast is no download: the selection downloads many.
          expect(
            find.byTooltip('Save to phone'),
            findsNothing,
          );
          expect(find.text('Hide played'), findsOneWidget);

          // Unsubscribing makes this page read only, and ends the selection.
          await tester.episode('Null safety deep dive').longPress();
          expect(find.text('1 selected'), findsOneWidget);
          await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
          await tester.pumpAndSettle();
          expect(app.subscriptions.podcasts, isEmpty);
          expect(find.text('1 selected'), findsNothing);
          const unsubscribed = 'Subscribe to play or download episodes.';
          expect(find.text(unsubscribed), findsOneWidget);
          expect(find.byTooltip('Play'), findsNothing);
          expect(find.byTooltip('More'), findsNothing);
          await tester.episode('Null safety deep dive').tap();
          expect(playback.calls, isEmpty);

          // A new subscription gives the actions back, here too.
          await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
          await tester.pumpAndSettle();
          expect(find.text(unsubscribed), findsNothing);
          expect(find.byTooltip('Play'), findsNWidgets(2));
          await tester.episode('Null safety deep dive').tap();
          expect(playback.calls, ['playEpisode 1']);

          await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
          await tester.pumpAndSettle();
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(
            find.textContaining('No podcasts yet'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'marks queued episodes with their place in line',
        (
          tester,
        ) async {
          final app = await pumpApp(tester);
          final playback = app.playback;
          await openDartWeekly(tester);
          expect(
            find.byIcon(Icons.queue_music),
            findsNothing,
          );

          final third = Episode(
            audioUrl: AudioUrl(Uri.parse('https://example.com/2.mp3')),
            guid: EpisodeId('2'),
            title: 'Third',
          );
          await playback.playEpisode(PodcastEpisode(dartPodcast, third));
          await playback.addToQueue(
            PodcastEpisode(
              dartPodcast,
              olderEpisode,
            ),
          );
          await playback.playNext(
            PodcastEpisode(
              dartPodcast,
              nullSafetyEpisode,
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byTooltip('In queue (#1)'),
            findsOneWidget,
          );
          expect(
            find.byTooltip('In queue (#2)'),
            findsOneWidget,
          );
          final badge = find.byIcon(Icons.queue_music);
          expect(
            tester.episode('Null safety deep dive').inRow(badge),
            findsOneWidget,
          );
          expect(
            tester.episode('Records and patterns').inRow(badge),
            findsOneWidget,
          );

          await playback.clearQueue();
          await tester.pumpAndSettle();
          expect(
            find.byIcon(Icons.queue_music),
            findsNothing,
          );
        },
      );

      testWidgets(
        'a first reading that fails says so, and a new try reads '
        'again: no episode yet',
        (tester) async {
          final network = FakeFeedFetcher(
            feed: PodcastFeed(
              episodes: const [],
              podcast: dartPodcast,
            ),
          )..offline = true;
          await pumpApp(tester, feedFetcher: network);
          await openDartWeekly(tester, subscribe: false);
          expect(
            find.text('Can’t load episodes.'),
            findsOneWidget,
          );

          network.offline = false;
          await tester.tap(find.text('Try again'));
          await tester.pumpAndSettle();
          expect(
            find.text('Can’t load episodes.'),
            findsNothing,
          );
          expect(
            find.text('No episodes yet.'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'a subscription never read shows the loader, not an empty '
        'list',
        (tester) async {
          final slow = Completer<void>();
          final network = FakeFeedFetcher()..offline = true;
          await pumpApp(tester, feedFetcher: network);
          await openDartWeekly(tester);
          network
            ..offline = false
            ..slow = slow.future;
          await tester.tap(find.text('Try again'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(
            find.text('No episodes yet.'),
            findsNothing,
          );
          expect(
            find.text('Can’t load episodes.'),
            findsNothing,
          );
          expect(
            find.bySemanticsLabel('Updating'),
            findsOneWidget,
          );

          slow.complete();
          await tester.pumpAndSettle();
          expect(
            find.text('Null safety deep dive'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'a subscription never read says that its episodes cannot '
        'load',
        (tester) async {
          final network = FakeFeedFetcher()..offline = true;
          await pumpApp(tester, feedFetcher: network);
          await openDartWeekly(tester);
          expect(
            find.text('No episodes yet.'),
            findsNothing,
          );
          expect(
            find.text('Can’t load episodes.'),
            findsOneWidget,
          );

          network.offline = false;
          await tester.tap(find.text('Try again'));
          await tester.pumpAndSettle();
          expect(
            find.text('Null safety deep dive'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'shows an offline banner for a saved copy of the feed',
        (
          tester,
        ) async {
          final network = FakeFeedFetcher();
          await pumpApp(tester, feedFetcher: network);
          await openDartWeekly(tester); // Read once: stored.
          expect(
            find.byIcon(Icons.cloud_off),
            findsNothing,
          );

          // Pull to refresh while offline: the stored episodes stay, flagged.
          network.offline = true;
          await tester.fling(
            find.text('Null safety deep dive'),
            const Offset(0, 400),
            1000,
          );
          await tester.pumpAndSettle();
          final today = lookupPodkastTexts(const Locale('en')).formatDate(DateTime.now());
          expect(
            find.text('Null safety deep dive'),
            findsOneWidget,
          );
          expect(
            find.textContaining('Offline · episodes as of $today'),
            findsOneWidget,
          );

          // Selecting works offline too.
          await tester.episode('Records and patterns').longPress();
          expect(find.text('1 selected'), findsOneWidget);
          await tester.episode('Null safety deep dive').tap();
          expect(find.text('2 selected'), findsOneWidget);
          expect(
            find.byIcon(Icons.cloud_off),
            findsOneWidget,
          );
        },
      );
    },
  );

  testWidgets(
    'a tap on a row plays, pauses, then plays again, like its button',
    (tester) async {
      final app = await pumpApp(tester);
      await openDartWeekly(tester);
      final calls = app.playback.calls;
      final episode = tester.episode(olderEpisode.title);
      final play = 'playEpisode ${olderEpisode.guid}';
      final title = episode.inRow(find.text(olderEpisode.title));
      // The icon of the row is a button apart, with its own ripple.
      final button = episode.inRow(find.byType(IconButton)).first;
      for (final target in [title, button]) {
        calls.clear();
        for (final expected in [play, 'pause', play]) {
          await tester.tap(target);
          await settle(tester);
          expect(calls.last, expected);
        }
        expect(calls, hasLength(3));
        await app.playback.pause();
        await settle(tester);
      }

      // Another episode starts: no pause.
      await episode.tap();
      await tester.episode(nullSafetyEpisode.title).tap();
      expect(
        calls.last,
        'playEpisode ${nullSafetyEpisode.guid}',
      );
    },
  );

  testWidgets(
    'pull to refresh on a podcast page',
    (tester) async {
      await pumpApp(tester);
      await openDartWeekly(tester);

      await tester.fling(
        find.text('Null safety deep dive'),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.text('Null safety deep dive'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'mark an episode as played, then unplayed, from its menu',
    (
      tester,
    ) async {
      final app = await pumpApp(tester);
      final playback = app.playback;
      await openDartWeekly(tester);
      final episode = tester.episode('Records and patterns');
      await episode.pickFromMenu('Mark as played');
      expect(
        playback.history
            .progressOf(
              PodcastEpisode(
                dartPodcast,
                olderEpisode,
              ),
            )
            ?.isFinished,
        isTrue,
      );
      expect(
        find.text('13 Nov 2026 · Played'),
        findsOneWidget,
      );

      await episode.pickFromMenu('Mark as unplayed');
      final progress = playback.history.progressOf(
        PodcastEpisode(
          dartPodcast,
          olderEpisode,
        ),
      );
      expect(progress?.isFinished, isFalse);
      expect(progress?.position, Duration.zero);
      expect(
        find.text('13 Nov 2026 · 38 min'),
        findsOneWidget,
      );
    },
  );
}
