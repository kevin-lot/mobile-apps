import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/subscriptions.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';

final _now = DateTime.utc(2026, 11, 25, 9);
final _show = Podcast(
  artworkUrl: ArtworkUrl(Uri.parse('https://example.com/art.jpg')),
  author: 'Jane',
  feedUrl: FeedUrl(
    Uri.parse(
      'https://example.com/feed.xml',
    ),
  ),
  title: 'Show',
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  group(
    'SubscriptionStore',
    () {
      test(
        'subscribes, persists and unsubscribes',
        () async {
          final store = SubscriptionStore(db, clock: () => _now);
          await store.load();
          expect(store.podcasts, isEmpty);

          await store.subscribe(_show);
          expect(
            store.isSubscribed(_show.feedUrl),
            isTrue,
          );

          final reloaded = SubscriptionStore(db);
          await reloaded.load();
          expect(reloaded.podcasts.single.title, 'Show');
          expect(reloaded.podcasts.single.author, 'Jane');
          expect(
            reloaded.podcasts.single.artworkUrl,
            _show.artworkUrl,
          );

          await reloaded.unsubscribe(_show.feedUrl);
          expect(
            reloaded.isSubscribed(_show.feedUrl),
            isFalse,
          );
          final again = SubscriptionStore(db);
          await again.load();
          expect(again.podcasts, isEmpty);
        },
      );

      test(
        'shows the podcast as its row is now: a renamed feed, new '
        'artwork',
        () async {
          final store = SubscriptionStore(db);
          await store.load();
          await store.subscribe(
            Podcast(
              artworkUrl: _show.artworkUrl,
              feedUrl: _show.feedUrl,
              id: PodcastIndexId(7),
              title: _show.title,
            ),
          );
          var notified = 0;
          store.addListener(() => notified++);

          // As a feed read does.
          await (db.update(db.podcasts)..where((p) => p.feedUrl.equals(_show.feedUrl.toString()))).write(
            const PodcastsCompanion(
              artworkUrl: Value('https://example.com/new.jpg'),
              title: Value('Show, renamed'),
            ),
          );
          await pumpEventQueue();

          final podcast = store.podcasts.single;
          expect(podcast.title, 'Show, renamed');
          expect(
            podcast.artworkUrl,
            Uri.parse('https://example.com/new.jpg'),
          );
          expect(podcast.id, 7); // From the directory, kept.
          expect(notified, greaterThan(0));
          store.dispose();
        },
      );

      test(
        'a row with a wrong address does not show, and stays',
        () async {
          const url = 'example.com/feed.xml';
          await db
              .into(db.podcasts)
              .insert(
                PodcastsCompanion.insert(
                  feedUrl: url,
                  title: 'Wrong',
                ),
              );
          await db
              .into(db.subscriptions)
              .insert(
                SubscriptionsCompanion.insert(
                  feedUrl: url,
                  subscribedAt: _now,
                ),
              );
          final store = SubscriptionStore(db);
          await store.load();

          expect(store.podcasts, isEmpty);
          expect(
            await db.select(db.podcasts).get(),
            hasLength(1),
          );
          expect(
            await db.select(db.subscriptions).get(),
            hasLength(1),
          );
        },
      );

      test(
        'sorts by title, ignoring case',
        () async {
          final store = SubscriptionStore(db);
          for (final title in ['zebra', 'Alpha', 'mango']) {
            await store.subscribe(
              Podcast(
                feedUrl: FeedUrl(Uri.parse('https://x.test/$title')),
                title: title,
              ),
            );
          }
          expect(
            store.podcasts.map((p) => p.title),
            ['Alpha', 'mango', 'zebra'],
          );
        },
      );
    },
  );
}
