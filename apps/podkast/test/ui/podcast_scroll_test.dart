/// The page of a podcast opens on the episode in the player.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/motion.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

final _podcast = Podcast(
  feedUrl: FeedUrl(
    Uri.directory(
      '/music/Podcasts/Long Talk',
    ),
  ),
  title: 'Long Talk',
);

final _show = PodcastFeed(
  episodes: [
    for (var i = 0; i < 300; i++)
      Episode(
        audioUrl: AudioUrl(
          Uri.file(
            '/music/Podcasts/Long Talk/$i.mp3',
          ),
        ),
        guid: EpisodeId('/music/Podcasts/Long Talk/$i.mp3'),
        // Rows of one and of two lines: their heights are different.
        title: i % 3 == 0 ? 'Episode $i ${'with a long title ' * 5}' : 'Ep. $i',
      ),
  ],
  podcast: _podcast,
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // Not the title in the mini player.
  Finder row(int index) {
    return find.descendant(
      matching: find.text(_show.episodes[index].title),
      of: find.byType(CustomScrollView),
    );
  }

  Future<TestApp> pumpHome(
    WidgetTester tester, {
    int? playing,
  }) async {
    final app = await pumpApp(
      tester,
      library: (db) => fakeLibrary(
        db: db,
        scanner: FakeScanner(shows: [_show]),
      ),
    );
    if (playing != null) {
      app.playback.nowPlaying.value = PodcastEpisode(_podcast, _show.episodes[playing]);
      await tester.pumpAndSettle();
    }
    return app;
  }

  Future<void> openPage(WidgetTester tester) async {
    await tester.tap(find.text('Long Talk').first);
    await tester.pumpAndSettle();
  }

  double offset(WidgetTester tester) {
    return tester.widget<CustomScrollView>(find.byType(CustomScrollView).last).controller?.offset ??
        fail('The page has a controller');
  }

  for (final reduceMotion in [false, true]) {
    for (final index in [20, 150, 299]) {
      testWidgets(
        'opens on the episode $index${reduceMotion ? ', no animation' : ''}',
        (tester) async {
          if (reduceMotion) {
            tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
              disableAnimations: true,
            );
            addTearDown(tester.platformDispatcher.clearAllTestValues);
          }
          await pumpHome(tester, playing: index);
          await openPage(tester);
          expect(row(index).hitTestable(), findsOneWidget);
          // The last one cannot go up to the middle.
          if (index != 299) {
            final page = tester.getRect(find.byType(CustomScrollView));
            expect(
              tester.getCenter(row(index)).dy,
              moreOrLessEquals(page.center.dy, epsilon: 30),
            );
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'nothing of this podcast in the player: the top',
    (tester) async {
      final app = await pumpHome(tester);
      app.playback.nowPlaying.value = PodcastEpisode(dartPodcast, olderEpisode);
      await tester.pumpAndSettle();
      await openPage(tester);
      expect(offset(tester), 0);
    },
  );

  testWidgets(
    'another episode starts: the open page does not move',
    (
      tester,
    ) async {
      final app = await pumpHome(tester, playing: 150);
      await openPage(tester);
      final before = offset(tester);
      app.playback.nowPlaying.value = PodcastEpisode(_podcast, _show.episodes[10]);
      await tester.pumpAndSettle();
      expect(offset(tester), before);
    },
  );

  testWidgets(
    'the episodes show during the scroll',
    (tester) async {
      await pumpHome(tester, playing: 150);
      await tester.tap(find.text('Long Talk').first);
      while (row(150).evaluate().isEmpty) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final entrance = find.ancestor(
        matching: find.byType(Entrance),
        of: row(150),
      );
      final fade = find.descendant(
        matching: find.byType(FadeTransition),
        of: entrance,
      );
      expect(
        tester.widget<FadeTransition>(fade.first).opacity.value,
        1,
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'a finger on the page stops the scroll',
    (tester) async {
      await pumpHome(tester, playing: 299);
      await tester.tap(find.text('Long Talk').first);
      while (find.byType(CustomScrollView).evaluate().isEmpty || offset(tester) == 0) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final finger = await tester.startGesture(tester.getCenter(find.byType(CustomScrollView).last));
      await tester.pump();
      final stopped = offset(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(
        offset(tester),
        moreOrLessEquals(stopped, epsilon: 1),
      );
      await finger.up();
      await tester.pumpAndSettle();
      expect(row(299), findsNothing);
    },
  );
}
