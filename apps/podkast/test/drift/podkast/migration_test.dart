// dart format width=80
// ignore_for_file: unused_local_variable, unused_import
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';

import 'generated/schema.dart';
import 'generated/schema_v10.dart' as v10;
import 'generated/schema_v11.dart' as v11;
import 'generated/schema_v12.dart' as v12;
import 'generated/schema_v13.dart' as v13;
import 'generated/schema_v14.dart' as v14;
import 'generated/schema_v15.dart' as v15;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;
import 'generated/schema_v6.dart' as v6;
import 'generated/schema_v7.dart' as v7;
import 'generated/schema_v8.dart' as v8;
import 'generated/schema_v9.dart' as v9;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group(
    'simple database migrations',
    () {
      // Checks each schema upgrade with an empty migration: a quick check that
      // the migrations change the schema right.
      const versions = GeneratedHelper.versions;
      for (final (i, fromVersion) in versions.indexed) {
        group(
          'from $fromVersion',
          () {
            for (final toVersion in versions.skip(i + 1)) {
              test(
                'to $toVersion',
                () async {
                  final schema = await verifier.schemaAt(fromVersion);
                  final db = AppDatabase(schema.newConnection());
                  await verifier.migrateAndValidate(db, toVersion);
                  await db.close();
                },
              );
            }
          },
        );
      }
    },
  );

  test(
    '3 to 4 keeps subscriptions and listening progress',
    () async {
      final subscription = v3.SubscriptionsData(
        feedUrl: 'https://example.com/dart.xml',
        podcastJson: '{"title":"Dart Weekly"}',
        // Raw SQL values: seconds since 1970, booleans as 0/1.
        subscribedAt: 1793491200,
      );
      const progress = v3.EpisodeProgressData(
        durationMs: 120000,
        episodeKey: 'https://example.com/dart.xml#1',
        finished: 0,
        positionMs: 60000,
        updatedAtMs: 1,
      );
      await verifier.testWithDataIntegrity(
        createItems: (batch, oldDb) {
          batch.insert(oldDb.subscriptions, subscription);
          batch.insert(oldDb.episodeProgress, progress);
        },
        createNew: v4.DatabaseAtV4.new,
        createOld: v3.DatabaseAtV3.new,
        newVersion: 4,
        oldVersion: 3,
        openTestedDatabase: AppDatabase.new,
        validateItems: (newDb) async {
          expect(
            await newDb.select(newDb.subscriptions).get(),
            [
              v4.SubscriptionsData(
                feedUrl: subscription.feedUrl,
                podcastJson: subscription.podcastJson,
                subscribedAt: subscription.subscribedAt,
              ),
            ],
          );
          expect(
            await newDb.select(newDb.episodeProgress).get(),
            [
              const v4.EpisodeProgressData(
                durationMs: 120000,
                episodeKey: 'https://example.com/dart.xml#1',
                finished: 0,
                positionMs: 60000,
                updatedAtMs: 1,
              ),
            ],
          );
          expect(
            await newDb.select(newDb.appleRatings).get(),
            isEmpty,
          );
        },
      );
    },
  );

  test(
    '4 to 5 turns saved feeds into podcasts and episodes',
    () async {
      const feedUrl = 'https://example.com/dart.xml';
      const xml = '''<?xml version="1.0"?>
<rss version="2.0" xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd">
  <channel>
    <title>Dart Weekly</title>
    <itunes:author>Bob</itunes:author>
    <item>
      <title>Null safety</title>
      <guid>ep-1</guid>
      <pubDate>Fri, 20 Nov 2026 12:00:00 GMT</pubDate>
      <itunes:duration>42:00</itunes:duration>
      <description>Show notes, &lt;b&gt;in full&lt;/b&gt;.</description>
      <enclosure url="https://example.com/1.mp3" type="audio/mpeg"/>
    </item>
    <item>
      <title>No guid</title>
      <enclosure url="https://example.com/2.mp3" type="audio/mpeg"/>
    </item>
  </channel>
</rss>''';
      const savedAt = 1795000000; // Seconds.

      await verifier.testWithDataIntegrity(
        createItems: (batch, oldDb) {
          batch
            ..insert(
              oldDb.subscriptions,
              const v4.SubscriptionsData(
                feedUrl: feedUrl,
                podcastJson:
                    '{"title":"Dart Weekly","feedUrl":"$feedUrl",'
                    '"id":7,"itunesId":42}',
                subscribedAt: savedAt,
              ),
            )
            ..insert(
              oldDb.feedCache,
              const v4.FeedCacheData(
                feedUrl: feedUrl,
                fetchedAt: savedAt,
                xml: xml,
              ),
            )
            // A copy that no longer parses is skipped, not fatal.
            ..insert(
              oldDb.feedCache,
              const v4.FeedCacheData(
                feedUrl: 'https://example.com/broken.xml',
                fetchedAt: savedAt,
                xml: '<html>',
              ),
            );
        },
        createNew: v5.DatabaseAtV5.new,
        createOld: v4.DatabaseAtV4.new,
        newVersion: 5,
        oldVersion: 4,
        openTestedDatabase: AppDatabase.new,
        validateItems: (newDb) async {
          final podcasts = await newDb.select(newDb.podcasts).get();
          expect(podcasts, hasLength(1));
          final podcast = podcasts.single;
          expect(podcast.title, 'Dart Weekly');
          expect(podcast.author, 'Bob');
          expect(podcast.podcastIndexId, 7);
          expect(podcast.itunesId, 42);
          expect(podcast.fetchedAt, savedAt);
          expect(podcast.etag, isNull);

          final episodes = await (newDb.select(
            newDb.episodes,
          )..orderBy([(e) => OrderingTerm(expression: e.feedOrder)])).get();
          expect(
            episodes.map((e) => e.title),
            ['Null safety', 'No guid'],
          );
          final first = episodes.first;
          expect(first.episodeKey, '$feedUrl#ep-1');
          expect(first.guid, 'ep-1');
          expect(first.durationMs, 42 * 60 * 1000);
          expect(
            first.publishedAt,
            DateTime.utc(2026, 11, 20, 12).millisecondsSinceEpoch ~/ 1000,
          );
          expect(
            first.description,
            'Show notes, <b>in full</b>.',
          );
          expect(first.firstSeenAt, savedAt);
          expect(first.removedAt, isNull);
          expect(episodes.last.guid, startsWith('h1:'));
        },
      );
    },
  );

  test(
    '4 to 5 keeps only the ids that the subscription has',
    () async {
      const savedAt = 1795000000; // Seconds.
      String feedUrl(String name) {
        return 'https://example.com/$name.xml';
      }

      v4.FeedCacheData saved(String name) {
        return v4.FeedCacheData(
          feedUrl: feedUrl(name),
          fetchedAt: savedAt,
          xml:
              '<rss version="2.0"><channel><title>$name</title></channel></rss>',
        );
      }

      v4.SubscriptionsData subscribed({
        required String ids,
        required String name,
      }) {
        return v4.SubscriptionsData(
          feedUrl: feedUrl(name),
          podcastJson: '{"title":"$name","feedUrl":"${feedUrl(name)}"$ids}',
          subscribedAt: savedAt,
        );
      }

      await verifier.testWithDataIntegrity(
        createItems: (batch, oldDb) {
          batch
            ..insert(
              oldDb.subscriptions,
              subscribed(ids: ',"id":7', name: 'index'),
            )
            ..insert(
              oldDb.subscriptions,
              subscribed(ids: '', name: 'none'),
            )
            ..insert(oldDb.feedCache, saved('index'))
            ..insert(oldDb.feedCache, saved('none'))
            // Not subscribed: no ids to read.
            ..insert(oldDb.feedCache, saved('other'));
        },
        createNew: v5.DatabaseAtV5.new,
        createOld: v4.DatabaseAtV4.new,
        newVersion: 5,
        oldVersion: 4,
        openTestedDatabase: AppDatabase.new,
        validateItems: (newDb) async {
          final podcasts = await newDb.select(newDb.podcasts).get();
          expect(
            {for (final p in podcasts) p.title: (p.podcastIndexId, p.itunesId)},
            {'index': (7, null), 'none': (null, null), 'other': (null, null)},
          );
        },
      );
    },
  );

  test(
    '6 to 7 points the queue, the player and downloads at episode '
    'rows, kept or added',
    () async {
      const feedUrl = 'https://example.com/dart.xml';
      const podcastJson =
          '{"title":"Dart Weekly","feedUrl":"$feedUrl","id":7,"itunesId":42}';
      String episodeJson(String guid) {
        return '{"guid":"$guid","title":"Copy of $guid",'
            '"audioUrl":"https://example.com/$guid.mp3",'
            '"publishedAt":"2026-11-20T12:00:00.000Z","durationMs":60000}';
      }

      await verifier.testWithDataIntegrity(
        createItems: (batch, oldDb) {
          batch
            ..insert(
              oldDb.podcasts,
              const v6.PodcastsData(feedUrl: feedUrl, title: 'Dart Weekly'),
            )
            // Stored: its row wins over the copy.
            ..insert(
              oldDb.episodes,
              const v6.EpisodesData(
                audioUrl: 'https://example.com/a.mp3',
                episodeKey: '$feedUrl#a',
                feedOrder: 0,
                feedUrl: feedUrl,
                firstSeenAt: 1,
                guid: 'a',
                title: 'Stored a',
              ),
            )
            ..insert(
              oldDb.queueItems,
              v6.QueueItemsData(
                episodeJson: episodeJson('a'),
                id: 1,
                podcastJson: podcastJson,
                position: 0,
              ),
            )
            // Gone from the database: added from the copy.
            ..insert(
              oldDb.queueItems,
              v6.QueueItemsData(
                episodeJson: episodeJson('b'),
                id: 2,
                podcastJson: podcastJson,
                position: 1,
              ),
            )
            ..insert(
              oldDb.currentEpisode,
              v6.CurrentEpisodeData(
                episodeJson: episodeJson('c'),
                id: 0,
                podcastJson: podcastJson,
              ),
            )
            // A podcast no longer stored at all (unsubscribed).
            ..insert(
              oldDb.downloads,
              v6.DownloadsData(
                createdAt: 5,
                episodeJson: episodeJson('d'),
                episodeKey: 'https://other.org/feed#d',
                filePath: '/downloads/d.mp3',
                podcastJson:
                    '{"title":"Other","feedUrl":"https://other.org/feed"}',
                receivedBytes: 10,
                status: 1,
              ),
            );
        },
        createNew: v7.DatabaseAtV7.new,
        createOld: v6.DatabaseAtV6.new,
        newVersion: 7,
        oldVersion: 6,
        openTestedDatabase: AppDatabase.new,
        validateItems: (newDb) async {
          final queue = await (newDb.select(
            newDb.queueItems,
          )..orderBy([(q) => OrderingTerm(expression: q.position)])).get();
          expect(
            queue.map((q) => q.episodeKey),
            ['$feedUrl#a', '$feedUrl#b'],
          );
          expect(
            (await newDb.select(newDb.currentEpisode).getSingle()).episodeKey,
            '$feedUrl#c',
          );
          final download = await newDb.select(newDb.downloads).getSingle();
          expect(
            download.episodeKey,
            'https://other.org/feed#d',
          );
          expect(download.filePath, '/downloads/d.mp3');

          final episodes = {
            for (final e in await newDb.select(newDb.episodes).get())
              e.episodeKey: e,
          };
          expect(
            episodes['$feedUrl#a']?.title,
            'Stored a',
          );
          expect(
            episodes['$feedUrl#b']?.title,
            'Copy of b',
          );
          expect(
            episodes['$feedUrl#b']?.durationMs,
            60000,
          );
          expect(
            episodes['$feedUrl#b']?.publishedAt,
            1795176000,
          );
          expect(episodes['$feedUrl#c'], isNotNull);
          expect(
            episodes['https://other.org/feed#d']?.title,
            'Copy of d',
          );
          final podcasts = await newDb.select(newDb.podcasts).get();
          expect(
            podcasts.map((p) => p.title),
            unorderedEquals(['Dart Weekly', 'Other']),
          );
        },
      );
    },
  );

  test(
    '7 to 8: online podcasts seen now (nothing new yet), local ones '
    'never',
    () async {
      await verifier.testWithDataIntegrity(
        createItems: (batch, oldDb) {
          batch
            ..insert(
              oldDb.podcasts,
              const v7.PodcastsData(
                feedUrl: 'https://example.com/dart.xml',
                title: 'Dart Weekly',
              ),
            )
            ..insert(
              oldDb.podcasts,
              const v7.PodcastsData(
                feedUrl: 'file:///music/Podcasts/Show',
                title: 'Show',
              ),
            );
        },
        createNew: v8.DatabaseAtV8.new,
        createOld: v7.DatabaseAtV7.new,
        newVersion: 8,
        oldVersion: 7,
        openTestedDatabase: AppDatabase.new,
        validateItems: (newDb) async {
          final seen = {
            for (final p in await newDb.select(newDb.podcasts).get())
              p.feedUrl: p.seenAt,
          };
          expect(
            seen['https://example.com/dart.xml'],
            isNotNull,
          );
          expect(
            seen['file:///music/Podcasts/Show'],
            isNull,
          );
        },
      );
    },
  );

  test(
    '8 to 9: subscriptions read their podcast row, added or completed '
    'from the copy',
    () async {
      const stored = 'https://example.com/dart.xml';
      const missing = 'https://example.com/imported.xml';
      await verifier.testWithDataIntegrity(
        createItems: (batch, oldDb) {
          batch
            ..insert(
              oldDb.podcasts,
              const v8.PodcastsData(feedUrl: stored, title: 'From the feed'),
            )
            ..insert(
              oldDb.subscriptions,
              const v8.SubscriptionsData(
                feedUrl: stored,
                podcastJson:
                    '{"title":"Copy","feedUrl":"$stored","id":7,'
                    '"artworkUrl":"https://example.com/art.jpg"}',
                subscribedAt: 1,
              ),
            )
            ..insert(
              oldDb.subscriptions,
              const v8.SubscriptionsData(
                feedUrl: missing,
                podcastJson: '{"title":"Imported","feedUrl":"$missing"}',
                subscribedAt: 2,
              ),
            );
        },
        createNew: v9.DatabaseAtV9.new,
        createOld: v8.DatabaseAtV8.new,
        newVersion: 9,
        oldVersion: 8,
        openTestedDatabase: AppDatabase.new,
        validateItems: (newDb) async {
          final podcasts = {
            for (final p in await newDb.select(newDb.podcasts).get())
              p.feedUrl: p,
          };
          expect(podcasts[stored]?.title, 'From the feed');
          expect(podcasts[stored]?.podcastIndexId, 7);
          expect(
            podcasts[stored]?.artworkUrl,
            'https://example.com/art.jpg',
          );
          expect(podcasts[missing]?.title, 'Imported');
          expect(
            (await newDb.select(newDb.subscriptions).get()).map(
              (s) => s.feedUrl,
            ),
            unorderedEquals([stored, missing]),
          );
        },
      );
    },
  );

  test(
    '10 to 11: episodes keep their data, without chapters; each feed '
    'is read whole again',
    () async {
      const feed = 'https://example.com/dart.xml';
      await verifier.testWithDataIntegrity(
        createItems: (batch, oldDb) {
          batch
            ..insert(
              oldDb.podcasts,
              const v10.PodcastsData(
                etag: '"v1"',
                feedUrl: feed,
                lastModified: 'Thu, 26 Nov 2026',
                title: 'Dart Weekly',
              ),
            )
            ..insert(
              oldDb.episodes,
              const v10.EpisodesData(
                audioUrl: 'https://example.com/1.mp3',
                episodeKey: '$feed#1',
                feedOrder: 0,
                feedUrl: feed,
                firstSeenAt: 1,
                guid: '1',
                title: 'Null safety deep dive',
              ),
            );
        },
        createNew: v11.DatabaseAtV11.new,
        createOld: v10.DatabaseAtV10.new,
        newVersion: 11,
        oldVersion: 10,
        openTestedDatabase: AppDatabase.new,
        validateItems: (newDb) async {
          final episode = await newDb.select(newDb.episodes).getSingle();
          expect(episode.title, 'Null safety deep dive');
          expect(episode.chapters, isNull);
          expect(episode.chaptersUrl, isNull);
          expect(episode.fetchedChapters, isNull);
          final podcast = await newDb.select(newDb.podcasts).getSingle();
          expect(podcast.title, 'Dart Weekly');
          expect(podcast.etag, isNull);
          expect(podcast.lastModified, isNull);
        },
      );
    },
  );

  test(
    '11 to 12: the subscriptions and the folder shows keep their order by '
    'title; a feed only browsed has no place',
    () async {
      const local = 'file:///podcasts/alpha/';
      const subscribed = 'https://example.com/beta.xml';
      const browsed = 'https://example.com/aaa.xml';
      await verifier.testWithDataIntegrity(
        createItems: (batch, oldDb) {
          batch
            ..insert(
              oldDb.podcasts,
              const v11.PodcastsData(feedUrl: subscribed, title: 'beta'),
            )
            ..insert(
              oldDb.podcasts,
              const v11.PodcastsData(feedUrl: local, title: 'Alpha'),
            )
            ..insert(
              oldDb.podcasts,
              const v11.PodcastsData(feedUrl: browsed, title: 'Aaa'),
            )
            ..insert(
              oldDb.subscriptions,
              const v11.SubscriptionsData(feedUrl: subscribed, subscribedAt: 1),
            )
            ..insert(
              oldDb.episodes,
              const v11.EpisodesData(
                audioUrl: 'file:///podcasts/alpha/1.mp3',
                episodeKey: '$local#1',
                feedOrder: 0,
                feedUrl: local,
                firstSeenAt: 1,
                guid: '1',
                title: 'One',
              ),
            );
        },
        createNew: v12.DatabaseAtV12.new,
        createOld: v11.DatabaseAtV11.new,
        newVersion: 12,
        oldVersion: 11,
        openTestedDatabase: AppDatabase.new,
        validateItems: (newDb) async {
          final rows = await (newDb.select(
            newDb.libraryOrder,
          )..orderBy([(o) => OrderingTerm(expression: o.position)])).get();
          expect(
            [for (final row in rows) (row.feedUrl, row.position)],
            [(local, 0), (subscribed, 1)],
          );
        },
      );
    },
  );

  test(
    'v13 to v14 keeps the places, with no category',
    () async {
      const first = 'https://example.com/first.xml';
      const second = 'https://example.com/second.xml';
      await verifier.testWithDataIntegrity(
        createItems: (batch, oldDb) {
          batch.insertAll(
            oldDb.libraryOrder,
            const [
              v13.LibraryOrderData(feedUrl: second, position: 1),
              v13.LibraryOrderData(feedUrl: first, position: 0),
            ],
          );
        },
        createNew: v14.DatabaseAtV14.new,
        createOld: v13.DatabaseAtV13.new,
        newVersion: 14,
        oldVersion: 13,
        openTestedDatabase: AppDatabase.new,
        validateItems: (newDb) async {
          final rows = await (newDb.select(
            newDb.libraryOrder,
          )..orderBy([(o) => OrderingTerm(expression: o.position)])).get();
          expect(
            [
              for (final row in rows)
                (row.feedUrl, row.position, row.categoryId),
            ],
            [(first, 0, null), (second, 1, null)],
          );
          expect(
            await newDb.select(newDb.categories).get(),
            isEmpty,
          );
        },
      );
    },
  );

  test(
    'v14 to v15 keeps the links, with no known download',
    () async {
      const link = v14.FolderLinksData(
        feedUrl: 'https://example.com/feed.xml',
        folderUrl: 'file:///music/Show/',
      );
      await verifier.testWithDataIntegrity(
        createItems: (batch, oldDb) => batch.insert(oldDb.folderLinks, link),
        createNew: v15.DatabaseAtV15.new,
        createOld: v14.DatabaseAtV14.new,
        newVersion: 15,
        oldVersion: 14,
        openTestedDatabase: AppDatabase.new,
        validateItems: (newDb) async {
          final links = await newDb.select(newDb.folderLinks).get();
          expect(
            [for (final row in links) row.folderUrl],
            [link.folderUrl],
          );
          expect(
            await newDb.select(newDb.downloadedFiles).get(),
            isEmpty,
          );
        },
      );
    },
  );
}
