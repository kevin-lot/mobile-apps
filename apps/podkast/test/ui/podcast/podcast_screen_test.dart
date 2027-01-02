import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/podcast/episode_tile.dart' show playedOpacity;
import 'package:podkast/src/ui/podcast/podcast_screen.dart';
import 'package:podkast/src/ui/progress_play_button.dart';
import 'package:podkast/src/ui/texts.dart';
import 'package:shared_testing/support/frames_tester.dart';
import 'package:shared_testing/support/real_time_tester.dart';
import 'package:shared_testing/support/test_phone.dart';

import '../../support/app_harness.dart';
import '../../support/episode_on_screen.dart';
import '../../support/fakes.dart';
import '../../support/real_downloads.dart';
import '../../support/screen_alone.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// The page of Dart Weekly. Without [subscribed], as from a search.
  Future<TestApp> pumpPage(
    WidgetTester tester, {
    FakeFeedFetcher? feedFetcher,
    ListeningHistory? history,
    AppleRatingSource? ratingSource,
    Future<void> Function(ListeningHistory history)? seedProgress,
    bool subscribed = true,
  }) {
    return pumpApp(
      tester,
      app: screenAlone(PodcastScreen(podcast: dartPodcast)),
      feedFetcher: feedFetcher,
      history: history,
      ratingSource: ratingSource,
      seedProgress: seedProgress,
      subscribed: [if (subscribed) dartPodcast],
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
      await tester.settle();

      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.byTooltip('Mark as played'));
      await tester.settle();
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
      await tester.settle();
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
      await tester.settle();
      // The summary does not move when the button turns on.
      expect(tester.getTopLeft(strip).dy, top);

      // Next to played / total in the summary.
      await tester.tap(find.text('Hide played'));
      await tester.settle();
      expect(
        find.text('Records and patterns'),
        findsNothing,
      );
      expect(
        find.text('Null safety deep dive'),
        findsOneWidget,
      );

      await tester.tap(find.text('Show played'));
      await tester.settle();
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
      await tester.settle();
      await tester.tap(find.text('Hide played'));
      await tester.settle();
      expect(
        find.text('Records and patterns'),
        findsNothing,
      );
      expect(
        find.text('Every episode is played.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Show 2 played'));
      await tester.settle();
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

  for (final scale in const [1.5, 2.0]) {
    testWidgets(
      'font at $scale×: the page fits a phone',
      (tester) async {
        phone.size = const Size(412, 915);
        phone.textScale = scale;
        await pumpPage(tester);
        expect(tester.takeException(), isNull);
        // Its rows too, below the fold with the largest letters.
        await tester.dragUntilVisible(
          find.text('Records and patterns'),
          find.byType(CustomScrollView),
          const Offset(0, -200),
        );
        await tester.settle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'podcast page sums up the listening',
    (tester) async {
      final app = await pumpPage(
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
      final app = await pumpPage(tester);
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
      await pumpPage(tester);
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
      await pumpPage(
        tester,
        ratingSource: FakeRatingSource({
          ItunesId(77): const AppleRating(average: 4.62, count: 1546),
        }),
        subscribed: false,
      );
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
      await pumpPage(tester, subscribed: false);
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
      await pumpPage(tester, history: history);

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
      await pumpPage(tester, history: history);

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
      await pumpPage(tester, history: history);

      expect(
        find.text('20 Nov 2026 · 50 min'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'marks queued episodes with their place in line',
    (
      tester,
    ) async {
      final app = await pumpPage(tester);
      final playback = app.playback;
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
      await pumpPage(
        tester,
        feedFetcher: network,
        subscribed: false,
      );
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
      await pumpPage(tester, feedFetcher: network);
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
      await pumpPage(tester, feedFetcher: network);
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
      await pumpPage(tester, feedFetcher: network);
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

  testWidgets(
    'a tap on a row plays, pauses, then plays again, like its button',
    (tester) async {
      final app = await pumpPage(tester);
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
          await tester.settle();
          expect(calls.last, expected);
        }
        expect(calls, hasLength(3));
        await app.playback.pause();
        await tester.settle();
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
      await pumpPage(tester);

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
      final app = await pumpPage(tester);
      final playback = app.playback;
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

  testWidgets(
    'turning the phone keeps a podcast page as it was',
    (
      tester,
    ) async {
      phone.size = const Size(400, 900);
      await pumpPage(tester);
      expect(
        find.text('Null safety deep dive'),
        findsOneWidget,
      );
      expect(find.byType(MiniPlayer), findsOneWidget);

      for (final size in [const Size(900, 400), const Size(400, 900)]) {
        phone.size = size;
        await tester.settle();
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
    'Play next: the artwork flies to the mini player',
    (
      tester,
    ) async {
      await pumpPage(tester);
      await tester.episode('Null safety deep dive').tap();

      await tester.episode('Records and patterns').openMenu();
      await tester.tap(find.text('Play next'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final flight = find.byKey(const ValueKey('queue-flight'));
      expect(flight, findsOneWidget);

      await tester.settle();
      expect(flight, findsNothing);
    },
  );

  group(
    'with the podcasts folder',
    () {
      /// The page of Dart Weekly, subscribed, with an empty folder on the disk.
      Future<TestApp> pumpPageWithFolder(
        WidgetTester tester, {
        http.Client? downloadClient,
      }) {
        return pumpApp(
          tester,
          app: screenAlone(PodcastScreen(podcast: dartPodcast)),
          downloadClient: downloadClient ?? okServer,
          realFolder: true,
          subscribed: [dartPodcast],
        );
      }

      testWidgets(
        'a small ring while downloading, then the icon; the date and '
        'duration stay',
        (tester) async {
          final body = StreamController<List<int>>();
          final app = await pumpPageWithFolder(
            tester,
            downloadClient: MockClient.streaming(
              (_, _) async => http.StreamedResponse(body.stream, 200, contentLength: 2048),
            ),
          );
          final item = PodcastEpisode(dartPodcast, nullSafetyEpisode);

          // Started in real time (file I/O), not awaited: it ends with the body.
          await tester.runAsync(() async {
            unawaited(app.downloads.download(item));
          });
          await tester.runAsync(() async => body.add(List.filled(1024, 7)));
          await tester.waitUntil(
            'the download has a part of its file',
            () => (app.downloads.infoFor(item)?.progress ?? 0) > 0,
          );
          await tester.pumpAndSettle();
          final ring = tester.widget<ProgressRing>(
            find.descendant(
              matching: find.byType(ProgressRing),
              of: find.byTooltip('Downloading · 50 %'),
            ),
          );
          expect(ring.fraction, 0.5);
          expect(
            find.textContaining('20 Nov 2026 · 42 min'),
            findsOneWidget,
          );

          await tester.runAsync(() async {
            body.add(List.filled(1024, 7));
            unawaited(body.close());
          });
          await tester.waitUntil(
            'the download is done',
            () => app.downloads.infoFor(item)?.isDone ?? false,
          );
          await tester.pumpAndSettle();
          expect(
            find.byIcon(Icons.download_done),
            findsOneWidget,
          );
          expect(
            find.textContaining('20 Nov 2026 · 42 min'),
            findsOneWidget,
          );
          // In the folder, under the name that the app gives.
          expect(nullSafetyFile(app).existsSync(), isTrue);
        },
      );

      testWidgets(
        '"Delete from phone" in the menu of a downloaded episode',
        (
          tester,
        ) async {
          final app = await pumpPageWithFolder(tester);
          await download(tester, app, nullSafetyEpisode);
          expect(
            find.byIcon(Icons.download_done),
            findsOneWidget,
          );
          expect(find.text('1 offline'), findsOneWidget);

          await tester.episode('Null safety deep dive').openMenu();
          await tester.tap(find.text('Delete from phone'));
          await tester.pumpAndSettle();
          expect(
            find.byIcon(Icons.download_done),
            findsNothing,
          );
          await waitForDelete(tester, nullSafetyFile(app));

          expect(
            find.byIcon(Icons.download_done),
            findsNothing,
          );
          expect(
            find.textContaining('offline'),
            findsNothing,
          );
          expect(app.downloads.all, isEmpty);
        },
      );

      testWidgets(
        'unsubscribing can delete the downloads, not the files of the '
        'user',
        (tester) async {
          final app = await pumpPageWithFolder(tester);
          await download(tester, app, nullSafetyEpisode);
          await download(tester, app, olderEpisode);
          final mine = File('${app.root}/Dart Weekly/mine.mp3')..writeAsBytesSync([1]);

          await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
          await tester.pumpAndSettle();
          expect(
            find.text('Keep the 2 downloaded episodes?'),
            findsOneWidget,
          );
          await tester.tap(find.text('Delete'));
          await tester.waitUntil(
            'the user is not subscribed',
            () => app.subscriptions.podcasts.isEmpty,
          );
          await tester.pumpAndSettle();

          expect(
            nullSafetyFile(app).existsSync(),
            isFalse,
          );
          expect(mine.existsSync(), isTrue);
        },
      );

      testWidgets(
        '"Delete" in the selection of a podcast page has an undo',
        (tester) async {
          final app = await pumpPageWithFolder(tester);
          await download(tester, app, nullSafetyEpisode);

          await tester.episode('Null safety deep dive').longPress();
          await tester.tap(find.byTooltip('Delete from phone'));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsNothing);
          expect(
            find.textContaining('selected'),
            findsNothing,
          );
          expect(app.downloads.all, isEmpty);
          await tester.tap(find.text('Undo'));
          await tester.pumpAndSettle();
          expect(app.downloads.all, hasLength(1));

          await tester.episode('Null safety deep dive').longPress();
          await tester.tap(find.byTooltip('Delete from phone'));
          await tester.pumpAndSettle();
          await waitForDelete(tester, nullSafetyFile(app));
          expect(app.downloads.all, isEmpty);
        },
      );

      testWidgets(
        'a file of the folder that is no episode of the feed shows at '
        'the end of its page',
        (tester) async {
          final app = await pumpPageWithFolder(tester);
          await download(tester, app, nullSafetyEpisode);
          await tester.runAsync(() async {
            File('${app.root}/Dart Weekly/old talk.mp3').writeAsBytesSync([1]);
            unawaited(app.library.rescan());
          });
          await tester.waitUntil(
            'two downloads are there',
            () => app.library.files.length == 2,
          );
          await tester.pumpAndSettle();

          expect(
            find.text('Other files on this phone'),
            findsOneWidget,
          );
          await tester.dragUntilVisible(
            find.text('old talk'),
            find.byType(CustomScrollView),
            const Offset(0, -200),
          );
          expect(find.text('old talk'), findsOneWidget);
          expect(
            tester.getTopLeft(find.text('old talk')).dy,
            greaterThan(tester.getTopLeft(find.text('Records and patterns')).dy),
          );
        },
      );
    },
  );
}
