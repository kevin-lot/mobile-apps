import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/episode_source.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/feed_repository.dart';
import 'package:podkast/src/library/subscriptions.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/chapter.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/models/versions.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';

import '../support/fake_artworks.dart';
import '../support/fakes.dart';

class _FailingFetcher implements FeedFetcher {
  _FailingFetcher(this.failure);

  final SourceFailure failure;

  @override
  Future<Result<FeedFetch, SourceFailure>> fetchFeed(
    FeedUrl feedUrl, {
    ETag? etag,
    LastModified? lastModified,
  }) async {
    return Err(failure);
  }
}

/// Holds every download until [gate] opens, counting them.
class _GatedFetcher implements FeedFetcher {
  _GatedFetcher(
    this._inner,
    this._gate, {
    required this.onEnd,
    required this.onStart,
  });

  var started = 0;

  final void Function() onEnd;
  final void Function() onStart;
  final Future<void> _gate;
  final FeedFetcher _inner;

  @override
  Future<Result<FeedFetch, SourceFailure>> fetchFeed(
    FeedUrl feedUrl, {
    ETag? etag,
    LastModified? lastModified,
  }) async {
    started++;
    onStart();
    await _gate;
    onEnd();
    return _inner.fetchFeed(
      feedUrl,
      etag: etag,
      lastModified: lastModified,
    );
  }
}

extension on Episode {
  Episode withTitle(String title) {
    return Episode(
      audioUrl: audioUrl,
      duration: duration,
      guid: guid,
      publishedAt: publishedAt,
      title: title,
    );
  }
}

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

  Future<List<EpisodeRow>> rows() {
    return db.select(db.episodes).get();
  }

  EpisodeRow rowOf(
    List<EpisodeRow> all,
    Episode episode,
  ) {
    return all.singleWhere((r) => r.guid == episode.guid);
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    network = FakeFeedFetcher(etag: ETag('"v1"'));
    now = DateTime.utc(2026, 11, 26, 9);
  });
  tearDown(() => db.close());

  test(
    'nothing stored before the first read, then the feed',
    () async {
      final repo = repository();
      expect(
        await repo.read(dartPodcast.feedUrl),
        isNull,
      );

      valueOf(await repo.refresh(dartPodcast));
      final feed = (await repo.read(dartPodcast.feedUrl));
      expect(feed?.podcast.title, 'Dart Weekly');
      expect(
        feed?.episodes.map((e) => e.title),
        [
          'Null safety deep dive',
          'Records and patterns',
        ],
      );
      expect(
        feed?.episodes.first.duration,
        const Duration(minutes: 42),
      );
      expect(
        feed?.episodes.first.publishedAt,
        nullSafetyEpisode.publishedAt,
      );
      expect(feed?.cachedAt?.toUtc(), now);
    },
  );

  test(
    'each read checks the artwork, also after a 304',
    () async {
      final cover = ArtworkUrl(
        Uri.parse(
          'https://example.com/cover.jpg',
        ),
      );
      network.feed = PodcastFeed(
        episodes: [nullSafetyEpisode],
        podcast: Podcast(
          artworkUrl: cover,
          feedUrl: dartPodcast.feedUrl,
          title: 'Dart Weekly',
        ),
      );
      final artworks = FakeArtworks();
      final repo = FeedRepository(
        artworks: artworks,
        clock: () => now,
        db: db,
        fetcher: network,
      );
      valueOf(await repo.refresh(dartPodcast));
      expect(
        artworks.checks,
        [ArtworkCheck(force: false, url: cover)],
      );

      // Fresh: not read, so not checked.
      valueOf(await repo.refresh(dartPodcast));
      expect(artworks.checks, hasLength(1));

      valueOf(await repo.refresh(dartPodcast, force: true));
      await repo.refreshAll([dartPodcast]);
      expect(
        artworks.checks.skip(1),
        [
          ArtworkCheck(force: true, url: cover),
          ArtworkCheck(force: true, url: cover),
        ],
      );
      expect(network.requests, hasLength(3));
    },
  );

  test(
    'stores the chapters of the feed; another chapters file clears the '
    'chapters read from the old one',
    () async {
      const chapters = [Chapter(start: Duration.zero, title: 'Intro')];
      Episode withChapters(String url) {
        return Episode(
          audioUrl: nullSafetyEpisode.audioUrl,
          chapters: chapters,
          chaptersUrl: ChaptersUrl(Uri.parse(url)),
          guid: nullSafetyEpisode.guid,
          title: nullSafetyEpisode.title,
        );
      }

      network.feed = PodcastFeed(
        episodes: [withChapters('https://example.com/1.json')],
        podcast: dartPodcast,
      );
      final repo = repository();
      valueOf(await repo.refresh(dartPodcast));
      final stored = (await repo.read(dartPodcast.feedUrl))?.episodes.single;
      expect(stored?.chapters, chapters);
      expect(
        stored?.chaptersUrl,
        Uri.parse('https://example.com/1.json'),
      );

      await db
          .update(db.episodes)
          .write(
            const EpisodesCompanion(
              fetchedChapters: Value('[]'),
            ),
          );
      network.etag = ETag('"v2"');
      valueOf(await repo.refresh(dartPodcast, force: true));
      expect(
        (await rows()).single.fetchedChapters,
        '[]',
      );

      network
        ..etag = ETag('"v3"')
        ..feed = PodcastFeed(
          episodes: [withChapters('https://example.com/2.json')],
          podcast: dartPodcast,
        );
      valueOf(await repo.refresh(dartPodcast, force: true));
      expect(
        (await rows()).single.fetchedChapters,
        isNull,
      );
    },
  );

  test(
    'watch shows what is stored, then every change',
    () async {
      final repo = repository();
      final seen = <int?>[];
      final subscription = repo.watch(dartPodcast).listen((feed) => seen.add(feed?.episodes.length));
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      expect(seen, [null]);

      valueOf(await repo.refresh(dartPodcast));
      await pumpEventQueue();
      expect(seen.last, 2);
    },
  );

  test(
    'watch stays quiet when another feed is refreshed',
    () async {
      final repo = repository();
      valueOf(await repo.refresh(dartPodcast));
      var seen = 0;
      final subscription = repo.watch(dartPodcast).listen((_) => seen++);
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      expect(seen, 1);

      valueOf(
        await repo.refresh(
          Podcast(
            feedUrl: FeedUrl(Uri.parse('https://x/other.xml')),
            title: 'Other',
          ),
        ),
      );
      await pumpEventQueue();
      expect(seen, 1);

      // Its own refresh, even unchanged (a 304), shows: "saved at" moves.
      now = now.add(const Duration(hours: 2));
      valueOf(await repo.refresh(dartPodcast));
      await pumpEventQueue();
      expect(seen, 2);
    },
  );

  group(
    'when to download',
    () {
      test(
        'on open, only when older than an hour',
        () async {
          final repo = repository();
          valueOf(await repo.refresh(dartPodcast));
          now = now.add(const Duration(minutes: 59));
          valueOf(await repo.refresh(dartPodcast));
          expect(network.requests, hasLength(1));

          now = now.add(const Duration(minutes: 2));
          valueOf(await repo.refresh(dartPodcast));
          expect(network.requests, hasLength(2));
        },
      );

      test(
        'a pull always downloads',
        () async {
          final repo = repository();
          valueOf(await repo.refresh(dartPodcast));
          valueOf(await repo.refresh(dartPodcast, force: true));
          expect(network.requests, hasLength(2));
        },
      );

      test(
        'at start, subscriptions older than 6 hours, 4 at a time',
        () async {
          final podcasts = [
            for (var i = 0; i < 10; i++)
              Podcast(
                feedUrl: FeedUrl(Uri.parse('https://x/$i.xml')),
                title: 'P$i',
              ),
          ];
          final gate = Completer<void>();
          var running = 0, maxRunning = 0;
          final slow = _GatedFetcher(
            network,
            gate.future,
            onEnd: () => running--,
            onStart: () {
              running++;
              if (running > maxRunning) maxRunning = running;
            },
          );
          final repo = FeedRepository(clock: () => now, db: db, fetcher: slow);

          // Two are fresh (read 5 hours ago): skipped.
          final early = FeedRepository(
            clock: () => now,
            db: db,
            fetcher: network,
          );
          valueOf(await early.refresh(podcasts[0]));
          valueOf(await early.refresh(podcasts[1]));
          now = now.add(const Duration(hours: 5));

          final done = repo.refreshStale(podcasts);
          await pumpEventQueue();
          expect(maxRunning, 4);
          gate.complete();
          await done;
          expect(slow.started, 8);
        },
      );

      test(
        'concurrent refreshes of one feed share one download',
        () async {
          final repo = repository();
          (await Future.wait([
            repo.refresh(dartPodcast, force: true),
            repo.refresh(dartPodcast, force: true),
          ])).forEach(valueOf);
          expect(network.requests, hasLength(1));
        },
      );

      test(
        'sends the ETag back; 304 only touches the read time',
        () async {
          final repo = repository();
          valueOf(await repo.refresh(dartPodcast));
          final before = await rows();

          now = now.add(const Duration(hours: 2));
          valueOf(await repo.refresh(dartPodcast));
          expect(network.requests.last.etag, '"v1"');
          expect(await rows(), before);
          final podcast = await db.select(db.podcasts).getSingle();
          expect(podcast.fetchedAt?.toUtc(), now);
          expect(podcast.changedAt, isNotNull);
          expect(podcast.changedAt?.toUtc(), isNot(now));
        },
      );

      test(
        'offline: throws, what is stored stays',
        () async {
          final repo = repository();
          valueOf(await repo.refresh(dartPodcast));
          network.offline = true;
          expect(
            failureOf(await repo.refresh(dartPodcast, force: true)),
            isA<FeedNotRead>(),
          );
          expect(await rows(), hasLength(2));
        },
      );
    },
  );

  group(
    'merge rules',
    () {
      final newEpisode = Episode(
        audioUrl: AudioUrl(Uri.parse('https://example.com/new.mp3')),
        guid: EpisodeId('new'),
        publishedAt: DateTime.utc(2026, 11, 27),
        title: 'Macros',
      );

      void serve(List<Episode> episodes) {
        network
          ..etag = null
          ..feed = PodcastFeed(episodes: episodes, podcast: dartPodcast);
      }

      test(
        'new episodes are added, first seen now; others keep theirs',
        () async {
          final repo = repository();
          valueOf(await repo.refresh(dartPodcast));
          final firstRead = now;

          now = now.add(const Duration(days: 1));
          serve([newEpisode, nullSafetyEpisode, olderEpisode]);
          valueOf(await repo.refresh(dartPodcast, force: true));

          final all = await rows();
          expect(
            rowOf(all, newEpisode).firstSeenAt.toUtc(),
            now,
          );
          expect(
            rowOf(all, olderEpisode).firstSeenAt.toUtc(),
            firstRead,
          );
          final podcast = await db.select(db.podcasts).getSingle();
          expect(podcast.changedAt?.toUtc(), now);
        },
      );

      test(
        'changed episodes are updated in place',
        () async {
          final repo = repository();
          valueOf(await repo.refresh(dartPodcast));
          final firstRead = now;
          now = now.add(const Duration(days: 1));
          serve([nullSafetyEpisode.withTitle('Null safety, fixed'), olderEpisode]);
          valueOf(await repo.refresh(dartPodcast, force: true));

          final row = rowOf(await rows(), nullSafetyEpisode);
          expect(row.title, 'Null safety, fixed');
          expect(row.firstSeenAt.toUtc(), firstRead);
        },
      );

      test(
        'gone from the feed: deleted unless in use, then marked',
        () async {
          final repo = repository();
          serve([newEpisode, nullSafetyEpisode, olderEpisode]);
          valueOf(await repo.refresh(dartPodcast));
          // Only the older one is in use (listening progress).
          await db
              .into(db.episodeProgressEntries)
              .insert(
                EpisodeProgressEntriesCompanion.insert(
                  episodeKey: EpisodeKey(dartPodcast.feedUrl, olderEpisode.guid).value,
                  positionMs: 60000,
                  updatedAtMs: 1,
                ),
              );

          now = now.add(const Duration(days: 1));
          serve([newEpisode]);
          valueOf(await repo.refresh(dartPodcast, force: true));

          final all = await rows();
          expect(
            all.map((r) => r.guid),
            unorderedEquals(['new', '0']),
          );
          expect(
            rowOf(all, olderEpisode).removedAt?.toUtc(),
            now,
          );
          expect(rowOf(all, newEpisode).removedAt, isNull);
          // Still listed: it's in use.
          final feed = (await repo.read(dartPodcast.feedUrl));
          expect(
            feed?.episodes.map((e) => e.guid),
            ['new', '0'],
          );

          // Back in the feed: no longer marked.
          serve([newEpisode, olderEpisode]);
          valueOf(await repo.refresh(dartPodcast, force: true));
          expect(
            rowOf(await rows(), olderEpisode).removedAt,
            isNull,
          );
        },
      );

      test(
        'in use also means downloaded, queued or in the player',
        () async {
          final repo = repository();
          final a = newEpisode;
          final b = nullSafetyEpisode;
          final c = olderEpisode;
          serve([a, b, c]);
          valueOf(await repo.refresh(dartPodcast));
          await db
              .into(db.downloads)
              .insert(
                DownloadsCompanion.insert(
                  createdAt: now,
                  episodeKey: EpisodeKey(dartPodcast.feedUrl, a.guid).value,
                  filePath: '/tmp/a.mp3',
                  status: DownloadStatus.done,
                ),
              );
          await db
              .into(db.queueItems)
              .insert(
                QueueItemsCompanion.insert(
                  episodeKey: EpisodeKey(dartPodcast.feedUrl, b.guid).value,
                  position: 0,
                ),
              );
          await db
              .into(db.currentEpisode)
              .insert(
                CurrentEpisodeCompanion.insert(
                  episodeKey: EpisodeKey(dartPodcast.feedUrl, c.guid).value,
                  id: const Value(0),
                ),
              );

          serve(const []);
          valueOf(await repo.refresh(dartPodcast, force: true));
          expect(await rows(), hasLength(3));
          expect(
            (await rows()).every((r) => r.removedAt != null),
            isTrue,
          );
        },
      );

      test(
        'a broken document changes nothing',
        () async {
          final repo = repository();
          valueOf(await repo.refresh(dartPodcast));
          final broken = FeedRepository(
            clock: () => now,
            db: db,
            fetcher: _FailingFetcher(const UnreadableAnswer('Invalid XML')),
          );
          expect(
            failureOf(await broken.refresh(dartPodcast, force: true)),
            isA<FeedNotRead>(),
          );
          expect(await rows(), hasLength(2));
        },
      );

      test(
        'keeps the ids the directory knew',
        () async {
          final repo = repository();
          valueOf(
            await repo.refresh(
              Podcast(
                feedUrl: dartPodcast.feedUrl,
                id: PodcastIndexId(7),
                itunesId: ItunesId(42),
                title: 'Dart Weekly',
              ),
            ),
          );
          valueOf(await repo.refresh(dartPodcast, force: true));
          final feed = (await repo.read(dartPodcast.feedUrl));
          expect(feed?.podcast.id, 7);
          expect(feed?.podcast.itunesId, 42);
        },
      );
    },
  );

  test(
    'new episodes: those that arrived since the page was last open, '
    'not started',
    () async {
      final repo = repository();
      Future<int?> fresh() async {
        return (await repo.watchCounts().first)[dartPodcast.feedUrl]?.fresh;
      }

      final macros = Episode(
        audioUrl: AudioUrl(Uri.parse('https://example.com/new.mp3')),
        guid: EpisodeId('new'),
        publishedAt: DateTime.utc(2026, 11, 27),
        title: 'Macros',
      );
      // First read (subscribing): nothing is new.
      valueOf(await repo.refresh(dartPodcast));
      expect(await fresh(), 0);

      now = now.add(const Duration(days: 1));
      network
        ..etag = null
        ..feed = PodcastFeed(
          episodes: [macros, nullSafetyEpisode, olderEpisode],
          podcast: dartPodcast,
        );
      valueOf(await repo.refresh(dartPodcast, force: true));
      expect(await fresh(), 1);

      // Its page opened: seen.
      now = now.add(const Duration(minutes: 1));
      await repo.markSeen(dartPodcast.feedUrl);
      expect(await fresh(), 0);
    },
  );

  test(
    'latest episodes: the subscriptions\' episodes, newest first',
    () async {
      final repo = repository();
      final store = SubscriptionStore(db);
      await store.subscribe(dartPodcast);
      final browsed = Podcast(
        feedUrl: FeedUrl(
          Uri.parse(
            'https://example.com/other.xml',
          ),
        ),
        title: 'Browsed',
      );
      valueOf(await repo.refresh(dartPodcast));
      valueOf(await repo.refresh(browsed));

      final latest = await repo.watchLatest().first;
      expect(
        latest.map((i) => i.podcast.feedUrl).toSet(),
        {dartPodcast.feedUrl},
      );
      final dates = [for (final i in latest) ?i.episode.publishedAt];
      expect(dates, hasLength(latest.length));
      expect(
        dates,
        [...dates]..sort((a, b) => b.compareTo(a)),
      );
    },
  );

  test(
    'browsed and unsubscribed feeds are forgotten at start',
    () async {
      final repo = repository();
      final store = SubscriptionStore(db);
      await store.subscribe(dartPodcast);
      final browsed = Podcast(
        feedUrl: FeedUrl(
          Uri.parse(
            'https://example.com/other.xml',
          ),
        ),
        title: 'Browsed',
      );
      valueOf(await repo.refresh(dartPodcast));
      valueOf(await repo.refresh(browsed));
      expect(await repo.storedFeeds(), hasLength(2));

      await SubscriptionStore(db).load();
      expect(
        await repo.storedFeeds(),
        [dartPodcast.feedUrl],
      );
      expect(await rows(), hasLength(2));

      // Unsubscribed: kept until the next start, then forgotten.
      await store.unsubscribe(dartPodcast.feedUrl);
      expect(
        await repo.storedFeeds(),
        [dartPodcast.feedUrl],
      );
      await SubscriptionStore(db).load();
      expect(await repo.storedFeeds(), isEmpty);
      expect(await rows(), isEmpty);
    },
  );

  test(
    'a forgotten feed with a queued episode is read in full after a new '
    'subscription',
    () async {
      final repo = repository();
      final store = SubscriptionStore(db);
      await store.subscribe(dartPodcast);
      valueOf(await repo.refresh(dartPodcast));
      await db
          .into(db.queueItems)
          .insert(
            QueueItemsCompanion.insert(
              episodeKey: EpisodeKey(dartPodcast.feedUrl, olderEpisode.guid).value,
              position: 0,
            ),
          );
      await store.unsubscribe(dartPodcast.feedUrl);
      await SubscriptionStore(db).load();
      expect(await rows(), hasLength(1));

      now = now.add(const Duration(minutes: 1));
      await store.subscribe(dartPodcast);
      await repo.refreshStale([dartPodcast]);

      // The server would answer 304 to the old ETag.
      expect(network.requests.last.etag, isNull);
      expect(await rows(), hasLength(2));
      final counts = await repo.watchCounts().first;
      expect(counts[dartPodcast.feedUrl]?.fresh, 0);
    },
  );

  test(
    'forgetAll deletes the feeds, but not the episodes in use',
    () async {
      final repo = repository();
      final browsed = FeedUrl(
        Uri.parse(
          'https://example.com/browsed.xml',
        ),
      );
      final kept = FeedUrl(
        Uri.parse(
          'https://example.com/kept.xml',
        ),
      );
      for (final url in [dartPodcast.feedUrl, browsed, kept]) {
        valueOf(await repo.refresh(Podcast(feedUrl: url, title: 'Show')));
      }
      final queued = EpisodeKey(dartPodcast.feedUrl, olderEpisode.guid);
      await db
          .into(db.queueItems)
          .insert(
            QueueItemsCompanion.insert(
              episodeKey: queued.value,
              position: 0,
            ),
          );

      await repo.forgetAll(const []);
      expect(await repo.storedFeeds(), hasLength(3));

      await repo.forgetAll([dartPodcast.feedUrl, browsed]);
      // The queued episode keeps its podcast's row.
      expect(
        await repo.storedFeeds(),
        unorderedEquals([dartPodcast.feedUrl, kept]),
      );
      expect(
        (await rows()).map((r) => r.episodeKey),
        unorderedEquals([
          queued,
          EpisodeKey(kept, nullSafetyEpisode.guid),
          EpisodeKey(kept, olderEpisode.guid),
        ]),
      );
    },
  );
}
