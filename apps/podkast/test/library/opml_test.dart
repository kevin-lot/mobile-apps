import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/feed_repository.dart';
import 'package:podkast/src/library/opml.dart';
import 'package:podkast/src/library/subscriptions.dart';
import 'package:podkast/src/library/subscriptions_transfer.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:shared_result/testing.dart';

import '../support/fakes.dart';

final _nova = Podcast(
  feedUrl: FeedUrl(
    Uri.parse(
      'https://podcasts.nova.fr/la-derniere.xml',
    ),
  ),
  link: Uri.parse('https://nova.fr/la-derniere'),
  title: 'La dernière & co',
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group(
    'OPML',
    () {
      test(
        'written, then read back the same',
        () {
          final opml = writeOpml(
            [
              _nova,
              dartPodcast,
            ],
            now: DateTime.utc(2026, 12, 1, 21, 48),
          );

          expect(
            opml,
            contains('<dateCreated>Tue, 01 Dec 2026 21:48:00 GMT'),
          );
          expect(
            opml,
            contains('text="La dernière &amp; co"'),
          );
          final read = valueOf(readOpml(opml));
          expect(
            read.map((p) => (p.title, p.feedUrl, p.link)),
            [
              (_nova.title, _nova.feedUrl, _nova.link),
              (dartPodcast.title, dartPodcast.feedUrl, null),
            ],
          );
        },
      );

      test(
        'as other apps write it: folders, text only, copies, no feed',
        () {
          final read = valueOf(
            readOpml(
              '''
<?xml version="1.0"?>
<opml version="1.1">
  <head><title>Pocket Casts Feeds</title></head>
  <body>
    <outline text="feeds">
      <outline type="rss" text="Dart Weekly" xmlUrl=" https://example.com/dart.xml "/>
      <outline type="rss" text="Again" xmlUrl="https://example.com/dart.xml"/>
      <outline type="rss" xmlUrl="https://bare.example.org/feed"/>
    </outline>
    <outline text="A link, not a feed" htmlUrl="https://example.com"/>
    <outline text="Local" xmlUrl="file:///sdcard/feed.xml"/>
  </body>
</opml>
''',
            ),
          );
          expect(
            read.map((p) => (p.title, p.feedUrl.toString())),
            [
              ('Dart Weekly', 'https://example.com/dart.xml'),
              ('bare.example.org', 'https://bare.example.org/feed'),
            ],
          );
        },
      );

      test(
        'not OPML',
        () {
          expect(
            failureOf(readOpml('not xml <')),
            isA<NotOpml>(),
          );
          expect(
            failureOf(readOpml('<rss><channel/></rss>')),
            isA<NotOpml>(),
          );
        },
      );
    },
  );

  group(
    'export and import',
    () {
      late AppDatabase db;
      late SubscriptionStore subscriptions;
      late FeedRepository feeds;
      late Directory temp;

      setUp(() async {
        db = AppDatabase(NativeDatabase.memory());
        subscriptions = SubscriptionStore(db);
        await subscriptions.load();
        final artwork = ArtworkUrl(
          Uri.parse(
            'https://example.com/dart.png',
          ),
        );
        feeds = FeedRepository(
          db: db,
          fetcher: FakeFeedFetcher(
            feed: PodcastFeed(
              episodes: [nullSafetyEpisode],
              podcast: Podcast(
                artworkUrl: artwork,
                author: 'Bob',
                feedUrl: dartPodcast.feedUrl,
                title: 'Dart Weekly',
              ),
            ),
          ),
        );
        temp = Directory.systemTemp.createTempSync('podkast_opml_');
      });
      tearDown(() async {
        await db.close();
        temp.deleteSync(recursive: true);
      });

      test(
        'export: the podcasts, into a dated file, in the order given',
        () async {
          final export = await exportSubscriptions(
            [_nova, dartPodcast],
            Directory('${temp.path}/Download'),
            now: DateTime(2026, 12, 1, 9),
          );

          final file = valueOf(export);
          expect(
            file.path,
            '${temp.path}/Download/podkast-subscriptions-2026-12-01.opml',
          );
          expect(
            valueOf(readOpml(file.readAsStringSync())).map((p) => p.feedUrl),
            [_nova.feedUrl, dartPodcast.feedUrl],
          );
        },
      );

      test(
        'import: adds the new ones, completed from their feed',
        () async {
          await subscriptions.subscribe(_nova);
          final opml = writeOpml(
            [
              _nova,
              Podcast(
                feedUrl: dartPodcast.feedUrl,
                title: 'From OPML',
              ),
            ],
            now: DateTime.utc(2026),
          );

          final ImportCount(:added, :already) = valueOf(
            await importSubscriptions(
              feeds: feeds,
              opml: opml,
              subscriptions: subscriptions,
            ),
          );
          expect((added, already), (1, 1));
          expect(
            subscriptions.isSubscribed(dartPodcast.feedUrl),
            isTrue,
          );

          // Then, in the background, its feed is read.
          await pumpEventQueue();
          final imported = subscriptions.podcasts.singleWhere((p) => p.feedUrl == dartPodcast.feedUrl);
          expect(imported.title, 'Dart Weekly');
          expect(
            imported.artworkUrl,
            Uri.parse('https://example.com/dart.png'),
          );
          expect(
            await feeds.read(dartPodcast.feedUrl),
            isNotNull,
          );
        },
      );
    },
  );
}
