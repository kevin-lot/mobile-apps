import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/db/database.dart' show DownloadStatus;
import 'package:podkast/src/library/downloads.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/podcast/episode_menu.dart';
import 'package:shared_testing/support/real_time_tester.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';
import '../../support/screen_alone.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final item = PodcastEpisode(dartPodcast, olderEpisode);

  /// The menu of [item], its download in the state [status].
  Widget menu({DownloadStatus? status}) {
    return screenAlone(
      Scaffold(
        body: EpisodeMenu(
          canDownload: true,
          download: status == null
              ? null
              : DownloadInfo(
                  createdAt: DateTime(2026, 12, 5),
                  filePath: FilePath('/tmp/episode.mp3'),
                  item: item,
                  status: status,
                ),
          item: item,
        ),
      ),
    );
  }

  Future<List<String>> open(WidgetTester tester) async {
    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    return [
      for (final line in tester.widgetList<ListTile>(find.byType(ListTile)))
        if (line.title case Text(:final data?)) data,
    ];
  }

  Future<void> close(WidgetTester tester) async {
    await tester.tapAt(const Offset(5, 500));
    await tester.pumpAndSettle();
  }

  Future<void> pick(
    WidgetTester tester,
    String line,
  ) async {
    await open(tester);
    await tester.tap(find.text(line));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'its lines follow the queue, the player and the played state',
    (tester) async {
      final app = await pumpApp(tester, app: menu());
      final playback = app.playback..nowPlaying.value = PodcastEpisode(dartPodcast, nullSafetyEpisode);
      // No "Add to queue": the order is set in Up next.
      expect(
        await open(tester),
        ['Play next', 'Mark as played', 'Download'],
      );
      await close(tester);

      await pick(tester, 'Play next');
      expect(playback.calls.last, 'playNext 0');
      expect(
        await open(tester),
        ['Remove from queue', 'Mark as played', 'Download'],
      );
      await close(tester);

      await pick(tester, 'Remove from queue');
      expect(playback.upNext.value, isEmpty);
      await playback.history.markPlayed(item);
      // In the player: nothing to "play next".
      playback.nowPlaying.value = item;
      expect(
        await open(tester),
        ['Mark as unplayed', 'Download'],
      );
    },
  );

  for (final (status, line) in [
    (null, 'Download'),
    (DownloadStatus.downloading, 'Cancel download'),
    (DownloadStatus.failed, 'Retry download'),
    (DownloadStatus.done, 'Delete from phone'),
  ]) {
    testWidgets(
      'a download ${status?.name ?? 'not started'}: "$line"',
      (tester) async {
        await pumpApp(tester, app: menu(status: status));
        expect(
          await open(tester),
          ['Play next', 'Mark as played', line],
        );
      },
    );
  }

  testWidgets(
    '"Download" starts the download',
    (tester) async {
      final app = await pumpApp(tester, app: menu(), realFolder: true);
      await pick(tester, 'Download');
      // The fake server answers 404: a download that starts ends as failed.
      await tester.waitUntil(
        'the download fails',
        () => app.downloads.infoFor(item)?.status == DownloadStatus.failed,
      );
    },
  );

  testWidgets(
    'a download asks first when space runs low',
    (tester) async {
      final app = await pumpApp(
        tester,
        app: menu(),
        realFolder: true,
        storage: FakeStorageSpace(100 * 1000 * 1000),
      );
      await pick(tester, 'Download');
      expect(
        find.text('Little space left'),
        findsOneWidget,
      );
      expect(
        find.textContaining('This episode: about'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(app.downloads.all, isEmpty);
    },
  );

  testWidgets(
    'without a folder, a download asks for one first',
    (tester) async {
      // The folder of the settings is not on the disk.
      final app = await pumpApp(tester, app: menu());
      await pick(tester, 'Download');
      expect(
        find.text('Podcasts folder'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(app.downloads.all, isEmpty);
    },
  );
}
