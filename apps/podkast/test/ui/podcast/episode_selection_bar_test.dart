import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/podcast/episode_selection_bar.dart';
import 'package:podkast/src/ui/row_selection.dart';

import '../../support/app_harness.dart';
import '../../support/fakes.dart';
import '../../support/screen_alone.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final episodes = [
    for (var i = 1; i <= 10; i++)
      PodcastEpisode(
        dartPodcast,
        Episode(
          audioUrl: AudioUrl(Uri.parse('https://example.com/$i.mp3')),
          duration: const Duration(minutes: 40),
          guid: EpisodeId('$i'),
          title: 'Episode $i',
        ),
      ),
  ];

  late int ends;
  setUp(() => ends = 0);

  /// The bar over a list of 10 episodes, the first [selected] ones selected.
  Widget bar({required int selected}) {
    final listed = [for (final item in episodes) item.key];
    var selection = const RowSelection<EpisodeKey>();
    for (final key in listed.take(selected)) {
      selection = selection.toggled(key, listed: listed);
    }
    return screenAlone(
      Scaffold(
        appBar: EpisodeSelectionBar(
          listed: episodes,
          onEnd: () => ends++,
          selection: selection,
        ),
      ),
    );
  }

  Future<void> press(
    WidgetTester tester,
    String action,
  ) async {
    await tester.tap(find.byTooltip(action));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'marks the selected episodes as played, then unplayed; up to 9, no question',
    (tester) async {
      final app = await pumpApp(tester, app: bar(selected: 9));
      bool? isPlayed(int index) {
        return app.playback.history.progressOf(episodes[index])?.isFinished;
      }

      await press(tester, 'Mark as played');
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.text('9 episodes marked as played'),
        findsOneWidget,
      );
      expect(ends, 1);
      expect(isPlayed(0), isTrue);
      expect(isPlayed(8), isTrue);
      expect(isPlayed(9), isNull);

      await press(tester, 'Mark as unplayed');
      expect(
        find.text('9 episodes marked as unplayed'),
        findsOneWidget,
      );
      expect(ends, 2);
      expect(isPlayed(0), isFalse);
    },
  );

  testWidgets(
    'more than 9 selected: asks first',
    (tester) async {
      final app = await pumpApp(tester, app: bar(selected: 10));
      await press(tester, 'Mark as played');
      expect(
        find.text('Mark as played 10 episodes?'),
        findsOneWidget,
      );

      // Declined: still selected.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(ends, 0);
      expect(
        app.playback.history.progressOf(episodes.first),
        isNull,
      );

      await press(tester, 'Mark as played');
      await tester.tap(find.widgetWithText(FilledButton, 'Mark as played'));
      await tester.pumpAndSettle();
      expect(
        find.text('10 episodes marked as played'),
        findsOneWidget,
      );
      expect(ends, 1);
      expect(
        app.playback.history.progressOf(episodes.last)?.isFinished,
        isTrue,
      );
    },
  );

  testWidgets(
    'downloading asks first when space runs low',
    (tester) async {
      // 1 GiB is kept free: 1.1 GB free leaves room for nothing.
      final app = await pumpApp(
        tester,
        app: bar(selected: 2),
        realFolder: true,
        storage: FakeStorageSpace(1100 * 1000 * 1000),
      );
      await press(tester, 'Download');
      expect(
        find.text('Little space left'),
        findsOneWidget,
      );
      expect(
        find.textContaining('2 episodes: about'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        find.text('Nothing to download'),
        findsOneWidget,
      );
      expect(app.downloads.all, isEmpty);
    },
  );
}
