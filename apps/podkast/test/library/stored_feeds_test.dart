/// The listening summary of a stored podcast, computed by the database. A
/// feed read fills it.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/feed_repository.dart';
import 'package:podkast/src/library/podcast_stats.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/models/versions.dart';
import 'package:podkast/src/playback/listening_history.dart';
import 'package:shared_result/testing.dart';

import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late FakeFeedFetcher network;
  var now = DateTime.utc(2026, 11, 26, 9);

  FeedRepository repository() {
    return FeedRepository(
      clock: () => now,
      db: db,
      fetcher: network,
    );
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    network = FakeFeedFetcher(etag: ETag('"v1"'));
    now = DateTime.utc(2026, 11, 26, 9);
  });
  tearDown(() => db.close());

  group(
    'listening summary, by the database',
    () {
      Episode episode(
        int n, {
        DateTime? at,
        int? minutes,
      }) {
        return Episode(
          audioUrl: AudioUrl(Uri.parse('https://example.com/e$n.mp3')),
          duration: minutes == null ? null : Duration(minutes: minutes),
          guid: EpisodeId('e$n'),
          publishedAt: at,
          title: 'E$n',
        );
      }

      // Weekly, with one undated and one without a duration.
      final episodes = [
        for (var i = 0; i < 14; i++)
          episode(
            i,
            at: DateTime.utc(2025, 1, 6).add(Duration(days: 7 * i)),
            minutes: i == 3 ? null : 30 + i,
          ),
        episode(99, minutes: 20),
      ];

      Future<FeedRepository> stored() async {
        network
          ..etag = null
          ..feed = PodcastFeed(episodes: episodes, podcast: dartPodcast);
        final repo = repository();
        valueOf(await repo.refresh(dartPodcast));
        return repo;
      }

      test(
        'counts played, started, and the time left',
        () async {
          final repo = await stored();
          final history = ListeningHistory(DatabaseProgressStore(db));
          await history.load();
          await history.markPlayed(PodcastEpisode(dartPodcast, episodes[0]));
          await history.markPlayed(PodcastEpisode(dartPodcast, episodes[5]));
          // Started (past 5 s), barely started (under 5 s: not counted), and
          // started past the end of what the feed says.
          await history.record(
            PodcastEpisode(dartPodcast, episodes[1]),
            position: const Duration(minutes: 10),
          );
          await history.record(
            PodcastEpisode(dartPodcast, episodes[2]),
            position: const Duration(seconds: 3),
          );
          await history.record(
            PodcastEpisode(dartPodcast, episodes[4]),
            duration: const Duration(minutes: 40),
            position: const Duration(minutes: 33),
          );

          final fromDb = await repo.watchStats(dartPodcast).first;
          expect(fromDb.total, 15);
          expect(fromDb.played, 2);
          expect(fromDb.started, 2);
          // E2 counts whole: started under 5 s. E4 counts by its own duration.
          // E3 has none. Also 21 in E1, 36 to 43 in E6 to E13, 20 undated.
          expect(
            fromDb.left,
            const Duration(minutes: 21 + 32 + 7 + 316 + 20),
          );
          expect(fromDb.leftIsPartial, isTrue);
          expect(fromDb.cadence, const Duration(days: 7));
          expect(
            fromDb.firstPublished,
            DateTime.utc(2025, 1, 6),
          );
        },
      );

      test(
        'the rhythm: the median gap of the latest 12 episodes',
        () async {
          List<Episode> weekly(
            int count, {
            int from = 0,
          }) {
            return [
              for (var i = 0; i < count; i++)
                episode(
                  from + i,
                  at: DateTime.utc(2026).add(Duration(days: 7 * i)),
                ),
            ];
          }

          Future<Duration?> cadenceOf(List<Episode> episodes) async {
            network
              ..etag = null
              ..feed = PodcastFeed(episodes: episodes, podcast: dartPodcast);
            final repo = repository();
            valueOf(await repo.refresh(dartPodcast, force: true));
            return (await repo.watchStats(dartPodcast).first).cadence;
          }

          // An old two-year hiatus doesn't count: only the latest 12.
          expect(
            await cadenceOf([episode(100, at: DateTime.utc(2024)), ...weekly(13)]),
            const Duration(days: 7),
          );
          // None with fewer than 4 dated episodes.
          expect(await cadenceOf(weekly(3)), isNull);
        },
      );

      test(
        'started and unplayed episodes, by podcast',
        () async {
          final repo = await stored();
          final history = ListeningHistory(DatabaseProgressStore(db));
          await history.load();
          final counts = <Map<FeedUrl, ListeningCounts>>[];
          final subscription = repo.watchCounts().listen(counts.add);
          addTearDown(subscription.cancel);
          await pumpEventQueue();
          expect(
            counts.last,
            {
              dartPodcast.feedUrl: ListeningCounts(fresh: 0, started: 0, unplayed: 15),
            },
          );

          await history.record(
            PodcastEpisode(dartPodcast, episodes[1]),
            position: const Duration(minutes: 10),
          );
          await history.record(
            PodcastEpisode(dartPodcast, episodes[2]),
            position: const Duration(minutes: 1),
          );
          // Barely started, or finished: not to finish.
          await history.record(
            PodcastEpisode(dartPodcast, episodes[3]),
            position: const Duration(seconds: 3),
          );
          await history.markPlayed(PodcastEpisode(dartPodcast, episodes[4]));
          await pumpEventQueue();

          // Barely started counts as unplayed, not as started.
          expect(
            counts.last,
            {
              dartPodcast.feedUrl: ListeningCounts(fresh: 0, started: 2, unplayed: 14),
            },
          );
        },
      );

      test(
        'counts the played episodes, and updates live',
        () async {
          final repo = await stored();
          final seen = <PodcastStats>[];
          final subscription = repo.watchStats(dartPodcast).listen(seen.add);
          addTearDown(subscription.cancel);
          await pumpEventQueue();
          expect(seen.last.played, 0);

          final history = ListeningHistory(DatabaseProgressStore(db));
          await history.markPlayed(PodcastEpisode(dartPodcast, episodes[2]));
          await pumpEventQueue();
          expect(seen.last.played, 1);
        },
      );

      test(
        'no rhythm with fewer than 4 dated episodes',
        () async {
          network
            ..etag = null
            ..feed = PodcastFeed(
              episodes: episodes.sublist(0, 3),
              podcast: dartPodcast,
            );
          final repo = repository();
          valueOf(await repo.refresh(dartPodcast));
          expect(
            (await repo.watchStats(dartPodcast).first).cadence,
            isNull,
          );
        },
      );
    },
  );
}
