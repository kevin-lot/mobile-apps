import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/subscriptions.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/queue_store.dart';
import 'package:podkast/src/playback/sleep_timer.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('DatabaseQueueStore keeps the order and episode details', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = DatabaseQueueStore(db);

    await store.save([_item('b'), _item('a'), _item('c')]);
    await store.save([_item('c'), _item('a')]); // Replaces, doesn't append.

    final loaded = await DatabaseQueueStore(db).load();
    expect(loaded.map((i) => i.episode.guid), ['c', 'a']);
    final first = loaded.first;
    expect(first.episode.duration, const Duration(minutes: 42));
    expect(first.episode.publishedAt, DateTime.utc(2026, 11, 20));
    expect(first.podcast.artworkUrl, Uri.parse('https://example.com/art.jpg'));
  });

  test('DatabaseQueueStore reads the episode rows: current details, kept '
      'when unsubscribed, left out once deleted', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = DatabaseQueueStore(db);
    await store.save([_item('a'), _item('b')]);
    await store.saveCurrent(_item('c'));

    // The feed renamed an episode: the queue shows the new title.
    await (db.update(db.episodes)..where((e) => e.guid.equals('a'))).write(
      const EpisodesCompanion(title: Value('Renamed')),
    );
    // Not subscribed (as after unsubscribing): the startup cleanup keeps
    // what the queue and the player point at.
    await SubscriptionStore(db).load();
    var loaded = await DatabaseQueueStore(db).load();
    expect(loaded.map((i) => i.episode.title), ['Renamed', 'Episode b']);
    expect((await store.loadCurrent())?.episode.guid, 'c');

    // A row gone (a deleted local file): left out, the rest still loads.
    await (db.delete(db.episodes)..where((e) => e.guid.equals('a'))).go();
    loaded = await DatabaseQueueStore(db).load();
    expect(loaded.map((i) => i.episode.guid), ['b']);
  });

  test('a stored key that Uri writes in another way: the episode still '
      'loads', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await DatabaseQueueStore(db).save([_item('a')]);
    const feedUrl = 'https://EXAMPLE.com/feed';
    const key = '$feedUrl#a';
    await db
        .update(db.podcasts)
        .write(const PodcastsCompanion(feedUrl: Value(feedUrl)));
    await db
        .update(db.episodes)
        .write(
          const EpisodesCompanion(
            episodeKey: Value(key),
            feedUrl: Value(feedUrl),
          ),
        );
    await db
        .update(db.queueItems)
        .write(const QueueItemsCompanion(episodeKey: Value(key)));

    final loaded = await DatabaseQueueStore(db).load();
    expect(loaded.map((i) => i.episode.guid), ['a']);
  });

  group('SleepTimer', () {
    test('end of episode with an unknown length waits for the end', () {
      final timer = SleepTimer()..startEndOfEpisode(Duration.zero);
      expect(timer.tick(const Duration(minutes: 5)), isFalse);
      expect(timer.isEndOfEpisode, isTrue);
    });

    test('expires once, then is cleared', () {
      final timer = SleepTimer()..start(const Duration(seconds: 2));
      expect(timer.tick(const Duration(seconds: 1)), isFalse);
      expect(timer.tick(const Duration(seconds: 1)), isTrue);
      expect(timer.isActive, isFalse);
      expect(timer.tick(const Duration(seconds: 1)), isFalse);
    });
  });
}

PodcastEpisode _item(String idText) => PodcastEpisode(
  Podcast(
    artworkUrl: ArtworkUrl(Uri.parse('https://example.com/art.jpg')),
    feedUrl: FeedUrl(Uri.parse('https://example.com/feed.xml')),
    title: 'Show',
  ),
  Episode(
    audioUrl: AudioUrl(Uri.parse('https://example.com/$idText.mp3')),
    duration: const Duration(minutes: 42),
    guid: EpisodeId(idText),
    publishedAt: DateTime.utc(2026, 11, 20),
    title: 'Episode $idText',
  ),
);
