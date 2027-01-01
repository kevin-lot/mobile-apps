import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/db/database.dart' show DownloadStatus;
import 'package:podkast/src/library/downloads.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/podcast/episode_tile.dart';
import 'package:podkast/src/ui/progress_play_button.dart';
import 'package:podkast/src/ui/texts.dart';

import '../support/fixtures.dart';

void main() {
  DownloadInfo info(
    DownloadStatus status, {
    int received = 0,
  }) {
    return DownloadInfo(
      createdAt: DateTime(2026, 12, 5),
      filePath: FilePath('/tmp/episode.mp3'),
      item: PodcastEpisode(dartPodcast, nullSafetyEpisode),
      receivedBytes: ByteSize(received),
      status: status,
      totalBytes: ByteSize(100),
    );
  }

  Widget badge(
    DownloadInfo download, {
    bool reduceMotion = false,
  }) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Center(child: DownloadBadge(download: download)),
      ),
      localizationsDelegates: podkastTextsDelegates,
    );
  }

  testWidgets(
    'failed: an error, with no ring',
    (tester) async {
      await tester.pumpWidget(badge(info(DownloadStatus.failed)));
      expect(
        find.byIcon(Icons.error_outline),
        findsOneWidget,
      );
      expect(find.byType(ProgressRing), findsNothing);
    },
  );

  testWidgets(
    'at the end, the ring closes, bursts, and the check pops in',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        badge(
          info(
            DownloadStatus.downloading,
            received: 60,
          ),
        ),
      );
      await tester.pumpWidget(
        badge(
          info(DownloadStatus.done, received: 100),
        ),
      );

      // The ring first, going to full.
      expect(
        tester.widget<ProgressRing>(find.byType(ProgressRing)).fraction,
        1,
      );
      expect(
        find.byIcon(Icons.download_done),
        findsNothing,
      );

      // Then the ring grows and fades out while the check comes in.
      await tester.pump(ProgressRing.glide + const Duration(milliseconds: 250));
      expect(
        find.byIcon(Icons.download_done),
        findsOneWidget,
      );
      final ring = find.ancestor(
        matching: find.byType(Opacity),
        of: find.byType(ProgressRing),
      );
      expect(
        tester.widget<Opacity>(ring.first).opacity,
        inExclusiveRange(0, 1),
      );

      await tester.pumpAndSettle();
      expect(find.byType(ProgressRing), findsNothing);
      expect(
        find.byIcon(Icons.download_done),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'without animations, the check at once',
    (tester) async {
      await tester.pumpWidget(
        badge(
          info(DownloadStatus.downloading),
          reduceMotion: true,
        ),
      );
      await tester.pumpWidget(
        badge(
          info(DownloadStatus.done),
          reduceMotion: true,
        ),
      );
      expect(
        find.byIcon(Icons.download_done),
        findsOneWidget,
      );
    },
  );
}
