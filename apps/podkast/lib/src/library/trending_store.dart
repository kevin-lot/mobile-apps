/// Podcast Index's "Trending", kept in the database: see [TrendingStore].
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:shared_result/result.dart';

import '../data/podcast_index_client.dart';
import '../data/source_failure.dart';
import '../db/database.dart';
import '../models/podcast.dart';
import 'freshness.dart';

/// What a refresh of "Trending" leaves in the database.
enum TrendingAnswer {
  /// Podcast Index lists nothing: no row, as before the first fetch.
  empty,

  listed,
}

/// The last "Trending" list: shown at once (even offline) by Find podcasts,
/// then refreshed when older than [maxAge].
class TrendingStore {
  TrendingStore({
    required this._db,
    required this._directory,
    DateTime Function()? clock,
    this.maxAge = MaxAge.trending,
  }) : _clock = clock ?? DateTime.now;

  final Duration maxAge;
  final DateTime Function() _clock;
  final AppDatabase _db;
  final PodcastDirectory _directory;

  /// Fetches the list again when it's stale (or [force]), and replaces the
  /// stored one. After a failure, the stored list stays.
  Future<Result<TrendingAnswer, SourceFailure>> refresh({
    bool force = false,
  }) async {
    if (!force && !await _isStale()) return const Ok(.listed);
    switch (await _directory.trending()) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final podcasts):
        await _store(podcasts);
        return Ok(podcasts.isEmpty ? .empty : .listed);
    }
  }

  /// The stored list, in order, then again after each refresh. Null when
  /// never fetched, or after the answer [TrendingAnswer.empty].
  Stream<List<Podcast>?> watch() =>
      (_db.select(
        _db.trendingPodcasts,
      )..orderBy([(t) => OrderingTerm(expression: t.position)])).watch().map(
        (rows) => rows.isEmpty
            ? null
            : [
                for (final row in rows)
                  if (Podcast.decode(row.podcastJson) case Ok(:final value))
                    value,
              ],
      );

  Future<bool> _isStale() async {
    final row =
        await (_db.selectOnly(_db.trendingPodcasts)
              ..addColumns([_db.trendingPodcasts.fetchedAt])
              ..limit(1))
            .getSingleOrNull();
    final fetchedAt = row?.read(_db.trendingPodcasts.fetchedAt);
    return isStale(fetchedAt, maxAge, now: _clock());
  }

  Future<void> _store(List<Podcast> podcasts) async {
    final now = _clock();
    await _db.transaction(() async {
      await _db.delete(_db.trendingPodcasts).go();
      await _db.batch(
        (batch) => batch.insertAll(_db.trendingPodcasts, [
          for (final (position, podcast) in podcasts.indexed)
            TrendingPodcastsCompanion.insert(
              fetchedAt: now,
              podcastJson: jsonEncode(podcast.toJson()),
              position: Value(position),
            ),
        ]),
      );
    });
  }
}
