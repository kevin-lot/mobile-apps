/// Online feeds stored in the database: read from there, refreshed from the
/// network. See design/podkast/architecture.md, "How data is kept".
library;

import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../data/episode_source.dart';
import '../data/rss_feed.dart';
import '../data/source_failure.dart';
import '../db/database.dart';
import '../models/addresses.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import '../models/versions.dart';
import '../shared_run.dart';
import 'artworks.dart';
import 'freshness.dart';
import 'podcast_stats.dart';
import 'stored_feeds.dart';
import 'stored_source.dart';

/// Stores online feeds as rows and keeps them up to date. The merge rules are
/// in design/podkast/feature/feeds.md.
class FeedRepository with StoredSource {
  FeedRepository({
    required this._db,
    required this._fetcher,
    this.artworks,
    DateTime Function()? clock,
    this.concurrency = 4,
    this.openMaxAge = MaxAge.feedOnOpen,
    this.startMaxAge = MaxAge.feedAtStart,
  }) : _clock = clock ?? DateTime.now,
       stored = StoredFeeds(_db);

  /// Refreshes in flight, shared by concurrent callers.
  final _inFlight = SharedRuns<FeedUrl, Result<void, SourceFailure>>();

  @override
  final Artworks? artworks;

  /// Feeds downloaded at once by [refreshStale].
  final int concurrency;

  @override
  final Duration openMaxAge;

  /// Starting or resuming the app refreshes subscriptions older than this.
  final Duration startMaxAge;

  @override
  final StoredFeeds stored;

  final DateTime Function() _clock;
  final AppDatabase _db;
  final FeedFetcher _fetcher;

  /// What the feed says about the episode, place in the feed aside.
  static bool _sameContent(
    EpisodeRow before,
    EpisodesCompanion after,
  ) {
    return before.title == after.title.value &&
        before.audioUrl == after.audioUrl.value &&
        before.chapters == after.chapters.value &&
        before.chaptersUrl == after.chaptersUrl.value &&
        before.mimeType == after.mimeType.value &&
        before.sizeInBytes == after.sizeInBytes.value &&
        before.description == after.description.value &&
        _sameSecond(
          before.publishedAt,
          after.publishedAt.value,
        ) &&
        before.durationMs == after.durationMs.value &&
        before.imageUrl == after.imageUrl.value &&
        before.link == after.link.value;
  }

  /// Dates are stored to the second.
  static bool _sameSecond(
    DateTime? a,
    DateTime? b,
  ) {
    return _seconds(a) == _seconds(b);
  }

  static int? _seconds(DateTime? date) {
    return date == null ? null : date.millisecondsSinceEpoch ~/ 1000;
  }

  /// Forgets a feed and its episodes (unsubscribed, or browsed only).
  Future<void> forget(FeedUrl feedUrl) {
    return forgetAll([feedUrl]);
  }

  Future<void> forgetAll(Iterable<FeedUrl> feedUrls) {
    return stored.forgetFeeds(feedUrls);
  }

  /// Its page is open: the episodes stored so far are no longer new.
  Future<void> markSeen(FeedUrl feedUrl) {
    return (_db.update(_db.podcasts)..where((p) => p.feedUrl.equals(feedUrl.toString()))).write(
      PodcastsCompanion(
        seenAt: Value(_clock()),
      ),
    );
  }

  @override
  DateTime now() {
    return _clock();
  }

  /// The stored feed, or null when never read.
  Future<PodcastFeed?> read(FeedUrl feedUrl) {
    return stored.read(feedUrl);
  }

  @override
  Future<Result<void, RefreshFailure>> readSource(
    Podcast podcast, {
    required bool force,
  }) async {
    if (await _refresh(podcast) case Err(:final failure)) {
      return Err(FeedNotRead(failure));
    }
    await checkArtworks([podcast.feedUrl], force: force);
    return const Ok(null);
  }

  /// Refreshes every one of [podcasts], whatever their age (a pull on the
  /// podcast list), [concurrency] at a time. Failures are logged.
  Future<void> refreshAll(Iterable<Podcast> podcasts) {
    return _refreshEach(podcasts.toList(), force: true);
  }

  /// Refreshes those of [podcasts] older than [startMaxAge], [concurrency]
  /// at a time. Failures are logged: the others carry on.
  Future<void> refreshStale(Iterable<Podcast> podcasts) async {
    await _refreshEach(
      [
        for (final podcast in podcasts)
          if (await isFeedStale(podcast.feedUrl, startMaxAge)) podcast,
      ],
      force: false,
    );
  }

  /// Every stored feed URL.
  Future<List<FeedUrl>> storedFeeds() async {
    return [
      for (final row in await _db.select(_db.podcasts).get()) ?FeedUrl.tryParse(row.feedUrl),
    ];
  }

  /// Started and unplayed episodes, by podcast: every stored podcast, the
  /// device folder's included (see [StoredFeeds.watchCounts]).
  Stream<Map<FeedUrl, ListeningCounts>> watchCounts() {
    return stored.watchCounts();
  }

  /// The latest episodes of the subscriptions (see
  /// [StoredFeeds.watchLatest]).
  Stream<List<PodcastEpisode>> watchLatest() {
    return stored.watchLatest();
  }

  Future<Result<void, SourceFailure>> _fetchAndMerge(Podcast known) async {
    final url = known.feedUrl.toString();
    final stored = await (_db.select(_db.podcasts)..where((p) => p.feedUrl.equals(url))).getSingleOrNull();
    final result = await _fetcher.fetchFeed(
      known.feedUrl,
      etag: ETag.tryParse(stored?.etag),
      lastModified: LastModified.tryParse(stored?.lastModified),
    );
    final now = _clock();
    switch (result) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: FeedNotModified()) when stored != null:
        await (_db.update(
          _db.podcasts,
        )..where((p) => p.feedUrl.equals(url))).write(PodcastsCompanion(fetchedAt: Value(now)));
      case Ok(value: FeedNotModified()):
        // No validators were sent: a 304 makes no sense.
        return const Err(
          UnreadableAnswer(
            'Unexpected "not modified"',
          ),
        );
      case Ok(value: final FeedFetched fetched):
        await _merge(
          fetched: fetched,
          known: known,
          now: now,
          stored: stored,
        );
    }
    return const Ok(null);
  }

  /// Which of [keys] have listening progress, a download, or a place in
  /// the queue or the player.
  Future<Set<EpisodeKey>> _inUse(Iterable<EpisodeKey> keys) async {
    final list = keys.toList();
    final marks = List.filled(list.length, '?').join(', ');
    final rows = await _db
        .customSelect(
          'SELECT k FROM (SELECT episode_key AS k FROM episode_progress '
          'UNION ${StoredFeeds.inUseKeysSql}) '
          'WHERE k IN ($marks)',
          readsFrom: {
            _db.episodeProgressEntries,
            _db.downloads,
            _db.queueItems,
            _db.currentEpisode,
          },
          variables: [for (final key in list) Variable<String>(key.value)],
        )
        .get();
    return {for (final row in rows) EpisodeKey.stored(row.read<String>('k'))};
  }

  Future<void> _merge({
    required FeedFetched fetched,
    required Podcast known,
    required DateTime now,
    required PodcastRow? stored,
  }) async {
    final url = known.feedUrl.toString();
    final feed = fetched.feed;
    await _db.transaction(() async {
      final existing = {
        for (final row in await (_db.select(_db.episodes)..where((e) => e.feedUrl.equals(url))).get())
          EpisodeKey.stored(row.episodeKey): row,
      };
      var changed = stored == null;
      final rows = <EpisodesCompanion>[];

      for (final (order, episode) in feed.episodes.indexed) {
        final key = EpisodeKey(known.feedUrl, episode.guid);
        final before = existing.remove(key);
        var row = StoredFeeds.rowOf(
          known.feedUrl,
          episode,
          order,
          firstSeenAt: before?.firstSeenAt ?? now,
        );
        // The chapters read from the old file do not match the new one.
        if (before != null && before.chaptersUrl != row.chaptersUrl.value) {
          row = row.copyWith(fetchedChapters: const Value(null));
        }
        if (before == null || before.removedAt != null || !_sameContent(before, row)) {
          changed = true;
        }
        rows.add(row);
      }
      // One statement prepared once, not a round trip per episode.
      await _db.batch((batch) => batch.insertAllOnConflictUpdate(_db.episodes, rows));

      // Gone from the feed: kept while in use, deleted when not.
      if (existing.isNotEmpty) {
        changed = true;
        final inUse = await _inUse(existing.keys);
        final keep = [
          for (final MapEntry(:key, value: row) in existing.entries)
            if (inUse.contains(key) && row.removedAt == null) key.value,
        ];
        final drop = [
          for (final key in existing.keys)
            if (!inUse.contains(key)) key.value,
        ];
        if (keep.isNotEmpty) {
          await (_db.update(
            _db.episodes,
          )..where((e) => e.episodeKey.isIn(keep))).write(EpisodesCompanion(removedAt: Value(now)));
        }
        if (drop.isNotEmpty) {
          await (_db.delete(_db.episodes)..where((e) => e.episodeKey.isIn(drop))).go();
        }
      }

      final podcast = feed.podcast;
      await _db
          .into(_db.podcasts)
          .insertOnConflictUpdate(
            PodcastsCompanion.insert(
              // A feed without artwork keeps the directory's.
              artworkUrl: Value(podcast.artworkUrl?.toString() ?? stored?.artworkUrl),
              author: Value(podcast.author),
              changedAt: Value(changed ? now : stored?.changedAt),
              description: Value(podcast.description),
              etag: Value(fetched.etag?.value),
              feedUrl: url,
              fetchedAt: Value(now),
              itunesId: Value(known.itunesId?.value ?? stored?.itunesId),
              lastModified: Value(fetched.lastModified?.value),
              link: Value(podcast.link?.toString()),
              podcastIndexId: Value(known.id?.value ?? stored?.podcastIndexId),
              // First read: what it has isn't new.
              seenAt: stored == null ? Value(now) : const Value.absent(),
              title: podcast.title,
            ),
          );
    });
  }

  Future<Result<void, SourceFailure>> _refresh(Podcast podcast) {
    return _inFlight.run(
      podcast.feedUrl,
      () => _fetchAndMerge(podcast),
    );
  }

  Future<void> _refreshEach(
    List<Podcast> podcasts, {
    required bool force,
  }) async {
    final pending = podcasts.iterator;
    Future<void> worker() async {
      while (pending.moveNext()) {
        final podcast = pending.current;
        if (await readSource(podcast, force: force) case Err(:final failure)) {
          debugPrint('Refresh of ${podcast.title} failed: $failure');
        }
      }
    }

    await Future.wait([for (var i = 0; i < concurrency; i++) worker()]);
  }
}
