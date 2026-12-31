import 'package:drift/drift.dart' show OrderingTerm;
import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../db/database.dart';
import '../library/stored_feeds.dart';
import '../models/podcast_episode.dart';

/// Persists the "up next" queue, and the episode in the player, across
/// restarts.
abstract interface class QueueStore {
  Future<List<PodcastEpisode>> load();

  /// The episode in the player when the app last ran, if any.
  Future<PodcastEpisode?> loadCurrent();

  Future<void> save(List<PodcastEpisode> queue);
  Future<void> saveCurrent(PodcastEpisode? current);
}

/// The queue and the player's episode as keys. The rows give current titles
/// and stay while in use ([StoredFeeds.inUseKeysSql]).
class DatabaseQueueStore implements QueueStore {
  DatabaseQueueStore(this._db) : _stored = StoredFeeds(_db);

  final AppDatabase _db;
  final StoredFeeds _stored;

  @override
  Future<List<PodcastEpisode>> load() async {
    final rows = await (_db.select(_db.queueItems)..orderBy([(q) => OrderingTerm(expression: q.position)])).get();
    return _itemsOf([
      for (final row in rows) EpisodeKey.stored(row.episodeKey),
    ]);
  }

  @override
  Future<PodcastEpisode?> loadCurrent() async {
    final row = await _db.select(_db.currentEpisode).getSingleOrNull();
    if (row == null) return null;
    final items = await _itemsOf([EpisodeKey.stored(row.episodeKey)]);
    return items.firstOrNull;
  }

  /// Rewrites the whole queue: it's short, and this keeps positions dense.
  @override
  Future<void> save(List<PodcastEpisode> queue) {
    return _db.transaction(() async {
      for (final item in queue) {
        await _stored.keep(item);
      }
      await _db.delete(_db.queueItems).go();
      await _db.batch((batch) {
        batch.insertAll(
          _db.queueItems,
          [
            for (final (index, item) in queue.indexed)
              QueueItemsCompanion.insert(
                episodeKey: item.key.value,
                position: index,
              ),
          ],
        );
      });
    });
  }

  @override
  Future<void> saveCurrent(PodcastEpisode? current) async {
    if (current == null) {
      await _db.delete(_db.currentEpisode).go();
      return;
    }
    await _stored.keep(current);
    await _db
        .into(_db.currentEpisode)
        .insertOnConflictUpdate(
          CurrentEpisodeCompanion.insert(
            episodeKey: current.key.value,
            id: const Value(0),
          ),
        );
  }

  /// The episodes of [keys], in order. A key whose row is gone (a deleted
  /// file) is left out.
  Future<List<PodcastEpisode>> _itemsOf(List<EpisodeKey> keys) async {
    final items = await _stored.itemsOf(keys);
    for (final key in keys) {
      if (!items.containsKey(key)) {
        debugPrint('Queue: no episode for $key, left out');
      }
    }
    return [for (final key in keys) ?items[key]];
  }
}

class InMemoryQueueStore implements QueueStore {
  List<PodcastEpisode> saved = const [];
  PodcastEpisode? current;

  @override
  Future<List<PodcastEpisode>> load() async {
    return saved;
  }

  @override
  Future<PodcastEpisode?> loadCurrent() async {
    return current;
  }

  @override
  Future<void> save(List<PodcastEpisode> queue) async {
    saved = List.of(queue);
  }

  @override
  Future<void> saveCurrent(PodcastEpisode? current) async {
    this.current = current;
  }
}
