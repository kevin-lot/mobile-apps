/// The chapters in the full player.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/chapter.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/player/chapters_sheet.dart';
import 'package:shared_testing/support/frames_tester.dart';

import '../../support/app_harness.dart';
import '../../support/episode_on_screen.dart';
import '../../support/fakes.dart';
import '../../support/player_on_page.dart';

final _chaptered = Episode(
  audioUrl: nullSafetyEpisode.audioUrl,
  chapters: const [
    Chapter(start: Duration.zero, title: 'Welcome'),
    Chapter(
      start: Duration(minutes: 5),
      title: 'Sound null safety',
    ),
    Chapter(
      start: Duration(minutes: 30),
      title: 'Questions',
    ),
  ],
  duration: nullSafetyEpisode.duration,
  guid: nullSafetyEpisode.guid,
  publishedAt: nullSafetyEpisode.publishedAt,
  title: nullSafetyEpisode.title,
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// The full player, with [episode] in it.
  Future<TestApp> openChapteredPlayer(
    WidgetTester tester, {
    required Episode episode,
    Caster? caster,
    FakeChaptersFetcher? chaptersFetcher,
  }) async {
    final app = await pumpPlayer(
      tester,
      caster: caster,
      chaptersFetcher: chaptersFetcher,
      item: PodcastEpisode(dartPodcast, episode),
    );
    await tester.episode(episode.title).openPlayer();
    return app;
  }

  testWidgets(
    'the full player shows the chapter that plays; a tap on one '
    'in the list seeks to its start',
    (tester) async {
      final app = await openChapteredPlayer(tester, episode: _chaptered);
      expect(find.text('Welcome'), findsOneWidget);

      await tester.tap(find.byTooltip('Chapters'));
      await tester.settle();
      expect(find.text('5:00'), findsOneWidget);
      await tester.tap(find.text('Sound null safety'));
      await tester.settle();
      expect(app.playback.calls.last, 'seek 300');
      // The sheet closed: the line shows the new chapter.
      expect(find.text('30:00'), findsNothing);
      expect(
        find.text('Sound null safety'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a chapters file of the feed comes first',
    (tester) async {
      final withFile = Episode(
        audioUrl: _chaptered.audioUrl,
        chapters: _chaptered.chapters,
        chaptersUrl: ChaptersUrl(Uri.parse('https://example.com/1.json')),
        duration: _chaptered.duration,
        guid: _chaptered.guid,
        title: _chaptered.title,
      );
      final chapters = FakeChaptersFetcher(
        chapters: const [Chapter(start: Duration.zero, title: 'From JSON')],
      );
      await openChapteredPlayer(
        tester,
        chaptersFetcher: chapters,
        episode: withFile,
      );
      expect(find.text('From JSON'), findsOneWidget);
      expect(
        chapters.asked,
        [Uri.parse('https://example.com/1.json')],
      );
    },
  );

  testWidgets(
    'without chapters, no chapter line',
    (tester) async {
      await openChapteredPlayer(tester, episode: nullSafetyEpisode);
      expect(find.byIcon(Icons.toc), findsNothing);
    },
  );

  testWidgets(
    'while casting, a chapter plays on the speaker',
    (tester) async {
      final caster = FakeCaster();
      final app = await openChapteredPlayer(
        tester,
        caster: caster,
        episode: _chaptered,
      );
      await tester.tap(find.byTooltip('Cast'));
      await tester.settle();
      await tester.tap(find.text('Kitchen'));
      await tester.settle();
      final phoneCalls = app.playback.calls.length;

      await tester.tap(find.byType(ChapterLine));
      await tester.settle();
      await tester.tap(find.text('Questions'));
      await tester.settle();
      expect(caster.calls.last, 'seekTo 1800');
      expect(app.playback.calls.length, phoneCalls);
      expect(find.text('Questions'), findsOneWidget);
    },
  );
}
