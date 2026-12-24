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

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('selecting episodes', () {
    Finder row(String title) =>
        find.ancestor(matching: find.byType(ListTile), of: find.text(title));

    testWidgets('an episode hidden as played leaves the selection', (
      tester,
    ) async {
      await pumpApp(
        tester,
        seedProgress: (history) =>
            history.markPlayed(PodcastEpisode(dartPodcast, olderEpisode)),
      );
      await openDartWeekly(tester);
      await tester.longPress(find.text('Records and patterns'));
      await settle(tester);
      await tester.tap(find.text('Null safety deep dive'));
      await settle(tester);
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(find.text('Hide played'));
      await settle(tester);

      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.byTooltip('Delete from phone'));
      await settle(tester);
      expect(find.text('Delete 1 episode?'), findsOneWidget);
    });

    testWidgets('a long press selects; the bar marks them as played', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      final playback = app.playback;
      await openDartWeekly(tester);

      await tester.longPress(find.text('Records and patterns'));
      await settle(tester);
      expect(find.text('1 selected'), findsOneWidget);
      // Selecting: no play buttons or menus, taps select.
      expect(find.byTooltip('More'), findsNothing);
      await tester.tap(find.text('Null safety deep dive'));
      await settle(tester);
      expect(find.text('2 selected'), findsOneWidget);
      expect(playback.calls.where((c) => c.startsWith('play')), isEmpty);
      expect(
        find.descendant(
          matching: find.byIcon(Icons.check_circle),
          of: row('Null safety deep dive'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Mark as played'));
      await settle(tester);

      expect(find.text('2 episodes marked as played'), findsOneWidget);
      expect(find.text('2 selected'), findsNothing);
      final history = playback.history;
      expect(
        history
            .progressOf(PodcastEpisode(dartPodcast, olderEpisode))
            ?.isFinished,
        true,
      );
      expect(
        history
            .progressOf(PodcastEpisode(dartPodcast, nullSafetyEpisode))
            ?.isFinished,
        true,
      );

      // And back to unplayed.
      await tester.longPress(find.text('Records and patterns'));
      await settle(tester);
      await tester.tap(find.byTooltip('Mark as unplayed'));
      await settle(tester);
      expect(
        history
            .progressOf(PodcastEpisode(dartPodcast, olderEpisode))
            ?.isFinished,
        false,
      );
    });

    testWidgets('back, the cross, or unselecting all ends selecting', (
      tester,
    ) async {
      await pumpApp(tester);
      await openDartWeekly(tester);

      await tester.longPress(find.text('Records and patterns'));
      await settle(tester);
      await tester.tap(find.text('Records and patterns'));
      await settle(tester);
      expect(find.textContaining('selected'), findsNothing);

      await tester.longPress(find.text('Records and patterns'));
      await settle(tester);
      await tester.tap(find.byTooltip('End selection'));
      await settle(tester);
      expect(find.textContaining('selected'), findsNothing);

      await tester.longPress(find.text('Records and patterns'));
      await settle(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.textContaining('selected'), findsNothing);
      // Still on the podcast's page.
      expect(find.text('Records and patterns'), findsOneWidget);
    });

    testWidgets('more than 9 selected: asks first', (tester) async {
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
          feed: PodcastFeed(episodes: many, podcast: dartPodcast),
        ),
      );
      final playback = app.playback;
      await openDartWeekly(tester);

      await tester.longPress(find.text('Episode 1'));
      await settle(tester);
      for (var i = 2; i <= 9; i++) {
        await tester.tap(find.text('Episode $i'));
        await settle(tester);
      }
      // 9: no question.
      await tester.tap(find.byTooltip('Mark as unplayed'));
      await settle(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('9 episodes marked as unplayed'), findsOneWidget);

      await tester.longPress(find.text('Episode 9'));
      await settle(tester);
      for (var i = 1; i <= 10; i++) {
        if (i == 9) continue;
        await tester.tap(find.text('Episode $i'));
        await settle(tester);
      }
      await tester.tap(find.byTooltip('Mark as played'));
      await settle(tester);
      expect(find.text('Mark as played 10 episodes?'), findsOneWidget);

      // Declined: still selected.
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(find.text('10 selected'), findsOneWidget);
      expect(
        playback.history
                .progressOf(PodcastEpisode(dartPodcast, many[0]))
                ?.isFinished ??
            false,
        isFalse,
      );

      await tester.tap(find.byTooltip('Mark as played'));
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Mark as played'));
      await settle(tester);
      expect(find.text('10 episodes marked as played'), findsOneWidget);
      expect(
        playback.history
            .progressOf(PodcastEpisode(dartPodcast, many[9]))
            ?.isFinished,
        true,
      );
    });

    Future<void> pumpTen(WidgetTester tester) async {
      // Tall enough for every episode: no scrolling.
      tester.view.physicalSize = const Size(800, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        feedFetcher: FakeFeedFetcher(
          feed: PodcastFeed(
            episodes: [
              for (var i = 1; i <= 10; i++)
                Episode(
                  audioUrl: AudioUrl(Uri.parse('https://example.com/m$i.mp3')),
                  guid: EpisodeId('m$i'),
                  title: 'Episode $i',
                ),
            ],
            podcast: dartPodcast,
          ),
        ),
      );
      await openDartWeekly(tester);
    }

    List<int> selectedNumbers(WidgetTester tester) => [
      for (var i = 1; i <= 10; i++)
        if (tester.widget<ListTile>(row('Episode $i')).selected) i,
    ];

    testWidgets('a long press while selecting selects a range, from the '
        'episode touched last', (tester) async {
      await pumpTen(tester);
      Future<void> longPress(int i) async {
        await tester.longPress(find.text('Episode $i'));
        await settle(tester);
      }

      await longPress(3);
      await longPress(7);
      expect(selectedNumbers(tester), [3, 4, 5, 6, 7]);

      // Unselected by a tap, still where the next range starts.
      await tester.tap(find.text('Episode 9'));
      await settle(tester);
      await tester.tap(find.text('Episode 9'));
      await settle(tester);
      await longPress(10);
      expect(selectedNumbers(tester), [3, 4, 5, 6, 7, 9, 10]);

      // Upwards too; a range only adds.
      await longPress(1);
      expect(selectedNumbers(tester), List.generate(10, (i) => i + 1));
      expect(find.text('10 selected'), findsOneWidget);
    });

    testWidgets('a selected row paints its own background, to stretch with '
        'the list', (tester) async {
      await pumpTen(tester);
      await tester.longPress(find.text('Episode 1'));
      await settle(tester);

      // The nearest Material, where a ListTile paints its background: the
      // row's own, not the page's under the list.
      final surface = tester.widget<Material>(
        find
            .ancestor(matching: find.byType(Material), of: row('Episode 1'))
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
    });

    testWidgets('played episodes can be hidden, and shown again', (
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
      expect(find.text('Records and patterns'), findsOneWidget);
      expect(find.text('Hide played'), findsOneWidget);
      await playback.history.markPlayed(
        PodcastEpisode(dartPodcast, olderEpisode),
      );
      await settle(tester);
      // The summary does not move when the button turns on.
      expect(tester.getTopLeft(strip).dy, top);

      // Next to played / total in the summary.
      await tester.tap(find.text('Hide played'));
      await settle(tester);
      expect(find.text('Records and patterns'), findsNothing);
      expect(find.text('Null safety deep dive'), findsOneWidget);

      await tester.tap(find.text('Show played'));
      await settle(tester);
      expect(find.text('Records and patterns'), findsOneWidget);
      expect(find.text('Hide played'), findsOneWidget);
    });

    testWidgets('the players take the colours of the podcast playing', (
      tester,
    ) async {
      await pumpApp(tester);
      ColorScheme miniColors() =>
          Theme.of(tester.element(find.byType(MiniPlayer))).colorScheme;
      final appColors = miniColors();

      await openDartWeekly(tester);
      await tester.tap(find.text('Null safety deep dive'));
      await settle(tester);

      expect(miniColors().primary, isNot(appColors.primary));
      await tester.tap(
        find.descendant(
          matching: find.text('Null safety deep dive'),
          of: find.byType(MiniPlayer),
        ),
      );
      await settle(tester);
      expect(
        Theme.of(tester.element(find.byType(PlayerScreen))).colorScheme.primary,
        miniColors().primary,
      );
    });

    testWidgets('downloading asks first when space runs low', (tester) async {
      // 1 GiB is kept free: 1.1 GB free leaves room for nothing.
      final app = await pumpApp(
        tester,
        realFolder: true,
        storage: FakeStorageSpace(1100 * 1000 * 1000),
      );
      await openDartWeekly(tester);

      await tester.longPress(find.text('Records and patterns'));
      await settle(tester);
      await tester.tap(find.text('Null safety deep dive'));
      await settle(tester);
      await tester.tap(find.byTooltip('Download'));
      await settle(tester);

      expect(find.text('Little space left'), findsOneWidget);
      expect(find.textContaining('2 episodes: about'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(find.text('Nothing to download'), findsOneWidget);
      expect(app.downloads.all, isEmpty);
    });

    testWidgets('one episode from the menu: the same question', (tester) async {
      final app = await pumpApp(
        tester,
        realFolder: true,
        storage: FakeStorageSpace(100 * 1000 * 1000),
      );
      await openDartWeekly(tester);

      await tester.tap(
        find.descendant(
          matching: find.byTooltip('More'),
          of: row('Records and patterns'),
        ),
      );
      await settle(tester);
      await tester.tap(find.text('Download'));
      await settle(tester);

      expect(find.text('Little space left'), findsOneWidget);
      expect(find.textContaining('This episode: about'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(app.downloads.all, isEmpty);
    });
  });

  group('episode menu', () {
    testWidgets('queues episodes, shown and editable in Up next', (
      tester,
    ) async {
      final app = await pumpApp(tester);
      final playback = app.playback;
      await openDartWeekly(tester);
      await tester.tap(find.text('Null safety deep dive'));
      await settle(tester);

      await pickFromEpisodeMenu(tester, 'Records and patterns', 'Play next');
      expect(playback.calls.last, 'playNext 0');
      expect(playback.upNext.value, hasLength(1));
      // The episode in the player: nothing to "play next".
      await tester.tap(
        find.descendant(
          matching: find.byTooltip('More'),
          of: find.ancestor(
            matching: find.byType(ListTile),
            of: find.text('Null safety deep dive'),
          ),
        ),
      );
      await settle(tester);
      expect(find.text('Play next'), findsNothing);
      await tester.tapAt(const Offset(5, 5));
      await settle(tester);
      // Queued already: the menu offers to remove it. No "Add to queue":
      // order is set in Up next.
      await tester.tap(
        find.descendant(
          matching: find.byTooltip('More'),
          of: find.ancestor(
            matching: find.byType(ListTile),
            of: find.text('Records and patterns'),
          ),
        ),
      );
      await settle(tester);
      expect(find.text('Remove from queue'), findsOneWidget);
      expect(find.text('Play next'), findsNothing);
      expect(find.text('Add to queue'), findsNothing);
      await tester.tapAt(const Offset(5, 5)); // Close the menu.
      await settle(tester);

      // Full player → Up next.
      await tester.tap(
        find.descendant(
          matching: find.text('Dart Weekly'),
          of: find.byType(MiniPlayer),
        ),
      );
      await settle(tester);
      await tester.ensureVisible(find.text('Up next (1)'));
      await tester.tap(find.text('Up next (1)'));
      await settle(tester);
      expect(find.byType(QueueScreen), findsOneWidget);
      // The queue is a sheet: the episode list stays behind it.
      Finder inQueue(Finder f) =>
          find.descendant(matching: f, of: find.byType(QueueScreen));
      expect(inQueue(find.text('Records and patterns')), findsOneWidget);

      // The current episode is shown above the queue.
      expect(find.text('Now playing'), findsOneWidget);
      // No button in the rows: a drag handle only.
      expect(find.byTooltip('Play now'), findsNothing);
      expect(find.byIcon(Icons.drag_handle), findsOneWidget);

      // A swipe removes it. The current episode stays on the page.
      await tester.drag(
        inQueue(find.text('Records and patterns')),
        const Offset(-500, 0),
      );
      await settle(tester);
      expect(playback.calls.last, 'removeFromQueue 0');
      expect(find.textContaining('Nothing queued'), findsOneWidget);
      expect(find.text('Now playing'), findsOneWidget);
      await playback.addToQueue(PodcastEpisode(dartPodcast, olderEpisode));
      await settle(tester);

      await tester.tap(find.text('Clear'));
      await settle(tester);
      expect(find.textContaining('Nothing queued'), findsOneWidget);
    });

    testWidgets('without a folder, a download asks for one first', (
      tester,
    ) async {
      // The folder of the settings is not on the disk.
      final app = await pumpApp(tester);
      await openDartWeekly(tester);

      await tester.tap(find.byTooltip('More').last);
      await settle(tester);
      await tester.tap(find.text('Download'));
      await settle(tester);
      expect(find.text('Podcasts folder'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(app.downloads.all, isEmpty);
    });

    testWidgets('download states follow the menu', (tester) async {
      final app = await pumpApp(tester, realFolder: true);
      await openDartWeekly(tester);

      // The fake server answers 404: the download fails, then can be retried.
      final more = find.descendant(
        matching: find.byTooltip('More'),
        of: find.ancestor(
          matching: find.byType(ListTile),
          of: find.text('Records and patterns'),
        ),
      );
      await tester.tap(more);
      await settle(tester);
      await tester.tap(find.text('Download'));
      await tester.pump(); // Not settle: the progress bar animates.
      // The download does real file I/O: let it run in real time.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await settle(tester);
      expect(
        app.downloads
            .infoFor(PodcastEpisode(dartPodcast, olderEpisode))
            ?.status,
        DownloadStatus.failed,
      );
      expect(find.byIcon(Icons.error_outline), findsOneWidget);

      await tester.tap(
        find.descendant(
          matching: find.byTooltip('More'),
          of: find.ancestor(
            matching: find.byType(ListTile),
            of: find.text('Records and patterns'),
          ),
        ),
      );
      await settle(tester);
      expect(find.text('Retry download'), findsOneWidget);
      // Local files have nothing to download.
    });
  });
}
