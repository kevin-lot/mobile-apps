/// The chapters in the full player.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/chapter.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/ui/player/chapters_sheet.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';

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

  Future<void> openChapteredPlayer(WidgetTester tester) async {
    await openDartWeekly(tester);
    await tester.episode('Null safety deep dive').tap();
    await tester.episode('Null safety deep dive').openPlayer();
  }

  FakeFeedFetcher feed() {
    return FakeFeedFetcher(
      feed: PodcastFeed(
        episodes: [_chaptered],
        podcast: dartPodcast,
      ),
    );
  }

  testWidgets(
    'the full player shows the chapter that plays; a tap on one '
    'in the list seeks to its start',
    (tester) async {
      final app = await pumpApp(tester, feedFetcher: feed());
      await openChapteredPlayer(tester);
      expect(find.text('Welcome'), findsOneWidget);

      await tester.tap(find.byTooltip('Chapters'));
      await settle(tester);
      expect(find.text('5:00'), findsOneWidget);
      await tester.tap(find.text('Sound null safety'));
      await settle(tester);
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
      await pumpApp(
        tester,
        chaptersFetcher: chapters,
        feedFetcher: FakeFeedFetcher(
          feed: PodcastFeed(
            episodes: [withFile],
            podcast: dartPodcast,
          ),
        ),
      );
      await openChapteredPlayer(tester);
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
      await pumpApp(tester);
      await openChapteredPlayer(tester);
      expect(find.byIcon(Icons.toc), findsNothing);
    },
  );

  testWidgets(
    'while casting, a chapter plays on the speaker',
    (tester) async {
      final caster = FakeCaster();
      final app = await pumpApp(
        tester,
        caster: caster,
        feedFetcher: feed(),
      );
      await openChapteredPlayer(tester);
      await tester.tap(find.byTooltip('Cast'));
      await settle(tester);
      await tester.tap(find.text('Kitchen'));
      await settle(tester);
      final phoneCalls = app.playback.calls.length;

      await tester.tap(find.byType(ChapterLine));
      await settle(tester);
      await tester.tap(find.text('Questions'));
      await settle(tester);
      expect(caster.calls.last, 'seekTo 1800');
      expect(app.playback.calls.length, phoneCalls);
      expect(find.text('Questions'), findsOneWidget);
    },
  );
}
