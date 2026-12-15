/// Downloading episodes, from a podcast's page to the settings.
library;

import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/library/downloads.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/podcast/episode_tile.dart';
import 'package:podkast/src/ui/progress_play_button.dart';
import 'package:shared_ui/text_link.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('downloads', () {
    /// A server that serves 1 KB of audio.
    final okServer = MockClient(
      (_) async => http.Response.bytes(List.filled(1024, 7), 200),
    );

    /// File I/O only progresses in real time: alternate real time and
    /// frames until [done].
    Future<void> settleIo(WidgetTester tester, bool Function() done) async {
      for (var i = 0; i < 50 && !done(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    /// File I/O needs real time; then frames settle, because the page's live
    /// queries run on the test clock.
    Future<void> downloadInRealTime(
      WidgetTester tester,
      DownloadManager downloads,
      Episode episode,
    ) async {
      var finished = false;
      await tester.runAsync(() async {
        unawaited(
          downloads
              .download(PodcastEpisode(dartPodcast, episode))
              .whenComplete(() => finished = true),
        );
      });
      await settleIo(tester, () => finished);
    }

    testWidgets('a small ring while downloading, then the icon; the date '
        'and duration stay', (tester) async {
      final body = StreamController<List<int>>();
      final app = await pumpApp(
        tester,
        downloadClient: MockClient.streaming(
          (_, _) async =>
              http.StreamedResponse(body.stream, 200, contentLength: 2048),
        ),
      );
      await openDartWeekly(tester);

      // Started in real time (file I/O), not awaited: it ends with the body.
      await tester.runAsync(() async {
        unawaited(
          app.downloads.download(
            PodcastEpisode(dartPodcast, nullSafetyEpisode),
          ),
        );
      });
      await tester.runAsync(() async => body.add(List.filled(1024, 7)));
      await settleIo(
        tester,
        () =>
            (app.downloads
                    .infoFor(PodcastEpisode(dartPodcast, nullSafetyEpisode))
                    ?.progress ??
                0) >
            0,
      );
      final ring = tester.widget<ProgressRing>(
        find.descendant(
          matching: find.byType(ProgressRing),
          of: find.byTooltip('Downloading · 50 %'),
        ),
      );
      expect(ring.fraction, 0.5);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.textContaining('20 Nov 2026 · 42 min'), findsOneWidget);

      await tester.runAsync(() async {
        body.add(List.filled(1024, 7));
        unawaited(body.close());
      });
      await settleIo(
        tester,
        () =>
            app.downloads
                .infoFor(PodcastEpisode(dartPodcast, nullSafetyEpisode))
                ?.isDone ??
            false,
      );
      expect(find.byIcon(Icons.download_done), findsOneWidget);
      expect(find.byType(ProgressRing), findsNWidgets(2)); // Play buttons.
      expect(find.textContaining('20 Nov 2026 · 42 min'), findsOneWidget);
    });

    testWidgets('listed in one screen, from the settings, and deletable', (
      tester,
    ) async {
      final app = await pumpApp(tester, downloadClient: okServer);
      final playback = app.playback;
      await downloadInRealTime(tester, app.downloads, nullSafetyEpisode);
      await downloadInRealTime(tester, app.downloads, olderEpisode);
      await tester.pumpAndSettle();

      // In the settings, opened from the logo.
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('2 episodes · 2 KB on this device'), findsOneWidget);
      await tester.tap(find.text('Downloads'));
      await tester.pumpAndSettle();
      expect(find.text('2 episodes · 2 KB on this device'), findsOneWidget);
      expect(find.text('Null safety deep dive'), findsOneWidget);
      expect(find.text('Records and patterns'), findsOneWidget);

      // No compact player here, as in the settings.
      expect(find.byType(MiniPlayer), findsNothing);
      // The state of each one, and no trash button.
      expect(find.byType(DownloadBadge), findsNWidgets(2));
      expect(find.byTooltip('Delete download'), findsNothing);

      // A tap plays nothing: the list is to free up space.
      final calls = playback.calls.length;
      await tester.tap(find.text('Records and patterns'));
      await tester.pumpAndSettle();
      expect(playback.calls, hasLength(calls));
      expect(find.byType(PlayerScreen), findsNothing);

      // A swipe deletes one (file deletion runs in real time).
      await tester.drag(
        find.text('Records and patterns'),
        const Offset(-500, 0),
      );
      await settleIo(tester, () => app.downloads.all.length == 1);
      expect(app.downloads.all, hasLength(1));
      expect(find.text('1 episode · 1 KB on this device'), findsOneWidget);
    });

    testWidgets('a swipe on a running download stops it, then deletes it', (
      tester,
    ) async {
      final body = StreamController<List<int>>();
      final app = await pumpApp(
        tester,
        downloadClient: MockClient.streaming(
          (_, _) async =>
              http.StreamedResponse(body.stream, 200, contentLength: 2048),
        ),
      );
      final item = PodcastEpisode(dartPodcast, nullSafetyEpisode);
      await tester.runAsync(() async {
        unawaited(app.downloads.download(item));
      });
      await tester.runAsync(() async => body.add(List.filled(1024, 7)));
      await settleIo(
        tester,
        () => (app.downloads.infoFor(item)?.progress ?? 0) > 0,
      );
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Downloads'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Downloading · 50 %'), findsOneWidget);

      await tester.drag(
        find.text('Null safety deep dive'),
        const Offset(500, 0),
      );
      await settleIo(tester, () => app.downloads.all.isEmpty);
      expect(app.downloads.all, isEmpty);
      expect(find.textContaining('No downloads.'), findsOneWidget);
      await tester.runAsync(() => body.close());
    });

    testWidgets('delete all asks first, and deletes nothing on cancel', (
      tester,
    ) async {
      final app = await pumpApp(tester, downloadClient: okServer);
      await downloadInRealTime(tester, app.downloads, nullSafetyEpisode);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('1 episode · 1 KB on this device'), findsOneWidget);
      await tester.tap(find.text('Downloads'));
      await tester.pumpAndSettle();
      // On the line of the title of the list, not in the top bar.
      final title = tester.getRect(
        find.text('1 episode · 1 KB on this device'),
      );
      expect(
        tester.getRect(find.text('Delete all')).center.dy,
        closeTo(title.center.dy, 1),
      );
      expect(find.widgetWithText(TextLink, 'Delete all'), findsOneWidget);

      await tester.tap(find.text('Delete all'));
      await tester.pumpAndSettle();
      expect(find.text('1 episode, 1 KB.'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(app.downloads.all, hasLength(1));

      await tester.tap(find.text('Delete all'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete all'));
      await settleIo(tester, () => app.downloads.all.isEmpty);
      expect(app.downloads.all, isEmpty);
      expect(find.textContaining('No downloads.'), findsOneWidget);
    });

    testWidgets('unsubscribing deletes downloads, after confirmation', (
      tester,
    ) async {
      final app = await pumpApp(tester, downloadClient: okServer);
      await openDartWeekly(tester); // Subscribes.
      await downloadInRealTime(tester, app.downloads, nullSafetyEpisode);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.download_done), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Its 1 downloaded episode (1 KB) will be deleted from this device.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(app.subscriptions.podcasts, hasLength(1));
      expect(app.downloads.all, hasLength(1));

      await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Unsubscribe and delete'),
      );
      await settleIo(tester, () => app.subscriptions.podcasts.isEmpty);
      expect(app.subscriptions.podcasts, isEmpty);
      expect(app.downloads.all, isEmpty);
    });
  });
}
