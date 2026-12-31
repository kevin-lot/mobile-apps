/// Acting on episodes: their menu, and selecting several.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/player/queue_screen.dart';
import 'package:shared_testing/real_time.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group(
    'selecting episodes',
    () {
      testWidgets(
        'an episode hidden as played leaves the selection',
        (
          tester,
        ) async {
          await pumpApp(
            tester,
            seedProgress: (history) => history.markPlayed(
              PodcastEpisode(
                dartPodcast,
                olderEpisode,
              ),
            ),
          );
          await openDartWeekly(tester);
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
        'a long press selects; the bar marks them as played',
        (
          tester,
        ) async {
          final app = await pumpApp(tester);
          final playback = app.playback;
          await openDartWeekly(tester);

          await tester.episode('Records and patterns').longPress();
          expect(find.text('1 selected'), findsOneWidget);
          // Selecting: no play buttons or menus, taps select.
          expect(find.byTooltip('More'), findsNothing);
          await tester.episode('Null safety deep dive').tap();
          expect(find.text('2 selected'), findsOneWidget);
          expect(
            playback.calls.where((c) => c.startsWith('play')),
            isEmpty,
          );
          expect(
            tester.episode('Null safety deep dive').inRow(find.byIcon(Icons.check_circle)),
            findsOneWidget,
          );

          await tester.tap(find.byTooltip('Mark as played'));
          await settle(tester);

          expect(
            find.text('2 episodes marked as played'),
            findsOneWidget,
          );
          expect(find.text('2 selected'), findsNothing);
          final history = playback.history;
          expect(
            history
                .progressOf(
                  PodcastEpisode(
                    dartPodcast,
                    olderEpisode,
                  ),
                )
                ?.isFinished,
            true,
          );
          expect(
            history
                .progressOf(
                  PodcastEpisode(
                    dartPodcast,
                    nullSafetyEpisode,
                  ),
                )
                ?.isFinished,
            true,
          );

          // And back to unplayed.
          await tester.episode('Records and patterns').longPress();
          await tester.tap(find.byTooltip('Mark as unplayed'));
          await settle(tester);
          expect(
            history
                .progressOf(
                  PodcastEpisode(
                    dartPodcast,
                    olderEpisode,
                  ),
                )
                ?.isFinished,
            false,
          );
        },
      );

      testWidgets(
        'back, the cross, or unselecting all ends selecting',
        (
          tester,
        ) async {
          await pumpApp(tester);
          await openDartWeekly(tester);

          await tester.episode('Records and patterns').longPress();
          await tester.episode('Records and patterns').tap();
          expect(
            find.textContaining('selected'),
            findsNothing,
          );

          await tester.episode('Records and patterns').longPress();
          await tester.tap(find.byTooltip('End selection'));
          await settle(tester);
          expect(
            find.textContaining('selected'),
            findsNothing,
          );

          await tester.episode('Records and patterns').longPress();
          await tester.binding.handlePopRoute();
          await settle(tester);
          expect(
            find.textContaining('selected'),
            findsNothing,
          );
          // Still on the podcast's page.
          expect(
            find.text('Records and patterns'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'more than 9 selected: asks first',
        (tester) async {
          // Tall enough for every episode: no scrolling.
          tester.view.physicalSize = const Size(800, 3000);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final many = [
            for (var i = 1; i <= 10; i++)
              Episode(
                audioUrl: AudioUrl(Uri.parse('https://example.com/m$i.mp3')),
                guid: EpisodeId('m$i'),
                title: 'Episode $i',
              ),
          ];
          final app = await pumpApp(
            tester,
            feedFetcher: FakeFeedFetcher(
              feed: PodcastFeed(
                episodes: many,
                podcast: dartPodcast,
              ),
            ),
          );
          final playback = app.playback;
          await openDartWeekly(tester);

          await tester.episode('Episode 1').longPress();
          for (var i = 2; i <= 9; i++) {
            await tester.episode('Episode $i').tap();
          }
          // 9: no question.
          await tester.tap(find.byTooltip('Mark as unplayed'));
          await settle(tester);
          expect(find.byType(AlertDialog), findsNothing);
          expect(
            find.text('9 episodes marked as unplayed'),
            findsOneWidget,
          );

          await tester.episode('Episode 9').longPress();
          for (var i = 1; i <= 10; i++) {
            if (i == 9) continue;
            await tester.episode('Episode $i').tap();
          }
          await tester.tap(find.byTooltip('Mark as played'));
          await settle(tester);
          expect(
            find.text('Mark as played 10 episodes?'),
            findsOneWidget,
          );

          // Declined: still selected.
          await tester.tap(find.text('Cancel'));
          await settle(tester);
          expect(find.text('10 selected'), findsOneWidget);
          expect(
            playback.history.progressOf(PodcastEpisode(dartPodcast, many[0]))?.isFinished ?? false,
            isFalse,
          );

          await tester.tap(find.byTooltip('Mark as played'));
          await settle(tester);
          await tester.tap(find.widgetWithText(FilledButton, 'Mark as played'));
          await settle(tester);
          expect(
            find.text('10 episodes marked as played'),
            findsOneWidget,
          );
          expect(
            playback.history.progressOf(PodcastEpisode(dartPodcast, many[9]))?.isFinished,
            true,
          );
        },
      );

      Episode numbered(int i) {
        return Episode(
          audioUrl: AudioUrl(Uri.parse('https://example.com/m$i.mp3')),
          guid: EpisodeId('m$i'),
          title: 'Episode $i',
        );
      }

      /// The page of a podcast with 10 episodes, the one of number [played]
      /// finished.
      Future<void> pumpTen(
        WidgetTester tester, {
        int? played,
      }) async {
        // Tall enough for every episode: no scrolling.
        tester.view.physicalSize = const Size(800, 3000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpApp(
          tester,
          feedFetcher: FakeFeedFetcher(
            feed: PodcastFeed(
              episodes: [for (var i = 1; i <= 10; i++) numbered(i)],
              podcast: dartPodcast,
            ),
          ),
          seedProgress: (history) async {
            if (played == null) return;
            await history.markPlayed(
              PodcastEpisode(
                dartPodcast,
                numbered(played),
              ),
            );
          },
        );
        await openDartWeekly(tester);
      }

      List<int> selectedNumbers(WidgetTester tester) {
        return [
          for (var i = 1; i <= 10; i++)
            if (tester.episode('Episode $i').isHighlighted) i,
        ];
      }

      testWidgets(
        'a long press while selecting selects a range, from the '
        'episode touched last',
        (tester) async {
          await pumpTen(tester);
          Future<void> longPress(int i) async {
            await tester.episode('Episode $i').longPress();
          }

          await longPress(3);
          await longPress(7);
          expect(selectedNumbers(tester), [3, 4, 5, 6, 7]);

          // Unselected by a tap, still where the next range starts.
          await tester.episode('Episode 9').tap();
          await tester.episode('Episode 9').tap();
          await longPress(10);
          expect(
            selectedNumbers(tester),
            [3, 4, 5, 6, 7, 9, 10],
          );

          // Upwards too; a range only adds.
          await longPress(1);
          expect(
            selectedNumbers(tester),
            List.generate(10, (i) => i + 1),
          );
          expect(find.text('10 selected'), findsOneWidget);
        },
      );

      testWidgets(
        'a range whose first episode is hidden: only the one of the '
        'long press',
        (tester) async {
          await pumpTen(tester, played: 5);
          await tester.episode('Episode 3').longPress();
          await tester.episode('Episode 5').tap();
          await tester.tap(find.text('Hide played'));
          await settle(tester);
          expect(find.text('Episode 5'), findsNothing);
          expect(find.text('1 selected'), findsOneWidget);

          await tester.episode('Episode 8').longPress();
          expect(find.text('2 selected'), findsOneWidget);
          for (final (number, selected) in [(3, true), (6, false), (8, true)]) {
            expect(
              tester.episode('Episode $number').isHighlighted,
              selected,
            );
          }
        },
      );

      testWidgets(
        'a selected row paints its own background, to stretch with '
        'the list',
        (tester) async {
          await pumpTen(tester);
          await tester.episode('Episode 1').longPress();

          // The nearest Material, where a ListTile paints its background: the
          // row's own, not the page's under the list.
          final surface = tester.widget<Material>(
            find
                .ancestor(
                  matching: find.byType(Material),
                  of: tester.episode('Episode 1').inRow(find.byType(ListTile)),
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

      testWidgets(
        'played episodes can be hidden, and shown again',
        (
          tester,
        ) async {
          final app = await pumpApp(tester);
          final playback = app.playback;
          await openDartWeekly(tester);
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
          final app = await pumpApp(tester);
          await openDartWeekly(tester);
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
        'downloading asks first when space runs low',
        (tester) async {
          // 1 GiB is kept free: 1.1 GB free leaves room for nothing.
          final app = await pumpApp(
            tester,
            realFolder: true,
            storage: FakeStorageSpace(1100 * 1000 * 1000),
          );
          await openDartWeekly(tester);

          await tester.episode('Records and patterns').longPress();
          await tester.episode('Null safety deep dive').tap();
          await tester.tap(find.byTooltip('Download'));
          await settle(tester);

          expect(
            find.text('Little space left'),
            findsOneWidget,
          );
          expect(
            find.textContaining('2 episodes: about'),
            findsOneWidget,
          );
          await tester.tap(find.text('Cancel'));
          await settle(tester);
          expect(
            find.text('Nothing to download'),
            findsOneWidget,
          );
          expect(app.downloads.all, isEmpty);
        },
      );

      testWidgets(
        'one episode from the menu: the same question',
        (tester) async {
          final app = await pumpApp(
            tester,
            realFolder: true,
            storage: FakeStorageSpace(100 * 1000 * 1000),
          );
          await openDartWeekly(tester);

          await tester.episode('Records and patterns').pickFromMenu('Download');

          expect(
            find.text('Little space left'),
            findsOneWidget,
          );
          expect(
            find.textContaining('This episode: about'),
            findsOneWidget,
          );
          await tester.tap(find.text('Cancel'));
          await settle(tester);
          expect(app.downloads.all, isEmpty);
        },
      );
    },
  );

  group(
    'episode menu',
    () {
      testWidgets(
        'queues episodes, shown and editable in Up next',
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
          // The episode in the player: nothing to "play next".
          await tester.episode('Null safety deep dive').openMenu();
          expect(find.text('Play next'), findsNothing);
          await tester.tapAt(const Offset(5, 5));
          await settle(tester);
          // Queued already: the menu offers to remove it. No "Add to queue":
          // order is set in Up next.
          await tester.episode('Records and patterns').openMenu();
          expect(
            find.text('Remove from queue'),
            findsOneWidget,
          );
          expect(find.text('Play next'), findsNothing);
          expect(find.text('Add to queue'), findsNothing);
          await tester.tapAt(const Offset(5, 5)); // Close the menu.
          await settle(tester);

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

          // The current episode is shown above the queue.
          expect(find.text('Now playing'), findsOneWidget);
          // No button in the rows.
          expect(find.byTooltip('Play now'), findsNothing);

          // A swipe removes it. The current episode stays on the page.
          await tester.drag(
            inQueue(find.text('Records and patterns')),
            const Offset(-500, 0),
          );
          await settle(tester);
          expect(playback.calls.last, 'removeFromQueue 0');
          expect(
            find.textContaining('Nothing queued'),
            findsOneWidget,
          );
          expect(find.text('Now playing'), findsOneWidget);
          await playback.addToQueue(
            PodcastEpisode(
              dartPodcast,
              olderEpisode,
            ),
          );
          await settle(tester);

          await tester.tap(find.text('Clear'));
          await settle(tester);
          expect(
            find.textContaining('Nothing queued'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'without a folder, a download asks for one first',
        (
          tester,
        ) async {
          // The folder of the settings is not on the disk.
          final app = await pumpApp(tester);
          await openDartWeekly(tester);

          await tester.episode('Records and patterns').pickFromMenu('Download');
          expect(
            find.text('Podcasts folder'),
            findsOneWidget,
          );
          await tester.tap(find.text('Cancel'));
          await settle(tester);
          expect(app.downloads.all, isEmpty);
        },
      );

      testWidgets(
        'download states follow the menu',
        (tester) async {
          final app = await pumpApp(tester, realFolder: true);
          await openDartWeekly(tester);

          // The fake server answers 404: the download fails, then can be retried.
          await tester.episode('Records and patterns').openMenu();
          await tester.tap(find.text('Download'));
          await tester.pump(); // Not settle: the progress bar animates.
          final item = PodcastEpisode(dartPodcast, olderEpisode);
          await tester.waitUntil(
            'the download fails',
            () => app.downloads.infoFor(item)?.status == DownloadStatus.failed,
          );
          await settle(tester);
          expect(
            find.byIcon(Icons.error_outline),
            findsOneWidget,
          );

          await tester.episode('Records and patterns').openMenu();
          expect(
            find.text('Retry download'),
            findsOneWidget,
          );
          // Local files have nothing to download.
        },
      );
    },
  );
}
