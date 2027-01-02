/// Latest episodes: the selection of episodes of two podcasts.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/ui/latest_episodes_screen.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';
import '../support/screen_alone.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'Latest episodes: the selection of the page of a podcast, also for '
    'episodes of two podcasts',
    (tester) async {
      final app = await pumpApp(
        tester,
        app: screenAlone(const LatestEpisodesScreen()),
        subscribed: [dartPodcast],
      );
      final other = Podcast(
        feedUrl: FeedUrl(
          Uri.parse(
            'https://example.com/other.xml',
          ),
        ),
        title: 'Other Show',
      );
      await app.subscriptions.subscribe(other);
      // The identifier of an episode of Dart Weekly, in another feed.
      final talk = Episode(
        audioUrl: AudioUrl(
          Uri.parse(
            'https://example.com/talk.mp3',
          ),
        ),
        guid: nullSafetyEpisode.guid,
        publishedAt: DateTime.utc(2026, 11, 25),
        title: 'The newest talk',
      );
      final item = PodcastEpisode(other, talk);
      for (final PodcastEpisode(:episode, :key, :podcast) in [
        item,
        PodcastEpisode(dartPodcast, nullSafetyEpisode),
        PodcastEpisode(dartPodcast, olderEpisode),
      ]) {
        await app.db
            .into(app.db.episodes)
            .insert(
              EpisodesCompanion.insert(
                audioUrl: '${episode.audioUrl}',
                episodeKey: key.value,
                feedOrder: 0,
                feedUrl: '${podcast.feedUrl}',
                firstSeenAt: DateTime.utc(2026, 11, 25),
                guid: episode.guid.value,
                publishedAt: Value(episode.publishedAt),
                title: episode.title,
              ),
            );
      }
      await tester.pumpAndSettle();
      await tester.episode(talk.title).longPress();
      expect(find.text('1 selected'), findsOneWidget);
      await tester.episode('Null safety deep dive').longPress();
      expect(find.text('2 selected'), findsOneWidget);

      await tester.tap(find.byTooltip('Mark as played'));
      await tester.pumpAndSettle();
      expect(
        find.text('2 episodes marked as played'),
        findsOneWidget,
      );
      expect(
        find.textContaining('selected'),
        findsNothing,
      );
      final history = app.playback.history;
      expect(
        history.progressOf(item)?.isFinished,
        isTrue,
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
        isTrue,
      );
      expect(
        history.progressOf(
          PodcastEpisode(
            dartPodcast,
            olderEpisode,
          ),
        ),
        isNull,
      );

      // Back ends the selection first.
      await tester.episode('Records and patterns').longPress();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.textContaining('selected'),
        findsNothing,
      );
      expect(
        find.text('Latest episodes'),
        findsOneWidget,
      );
    },
  );
}
