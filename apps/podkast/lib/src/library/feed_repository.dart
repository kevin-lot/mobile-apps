/// Online feeds stored in the database: read from there, refreshed from the
/// network. See design/podkast/architecture.md, "How data is kept".
library;

import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../data/episode_source.dart';
import '../data/rss_feed.dart';
import '../db/database.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import 'podcast_stats.dart';
import 'stored_feeds.dart';

/// Stores online feeds as rows and keeps them up to date. The merge rules are
/// in design/podkast/feature/feeds.md.
class FeedRepository implements EpisodeSource {
  FeedRepository({
    required this._db,
    required this._fetcher,
    DateTime Function()? clock,
    this.concurrency = 4,
    this.openMaxAge = const Duration(hours: 1),
    this.startMaxAge = const Duration(hours: 6),
  }) : _clock = clock ?? DateTime.now,
       _stored = StoredFeeds(_db);

  /// Refreshes in flight, shared by concurrent callers.
  final _inFlight = <Uri, Future<void>>{};

  /// Feeds downloaded at once by [refreshStale].
  final int concurrency;

  /// Opening a podcast's page refreshes it when older than this.
  final Duration openMaxAge;

  /// Starting or resuming the app refreshes subscriptions older than this.
  final Duration startMaxAge;

  final DateTime Function() _clock;
  final AppDatabase _db;
  final FeedFetcher _fetcher;
  final StoredFeeds _stored;

  /// What the feed says about the episode, place in the feed aside.
  static bool _sameContent(EpisodeRow before, EpisodesCompanion after) =>
      before.title == after.title.value &&
      before.audioUrl == after.audioUrl.value &&
      before.chapters == after.chapters.value &&
      before.chaptersUrl == after.chaptersUrl.value &&
      before.mimeType == after.mimeType.value &&
      before.sizeInBytes == after.sizeInBytes.value &&
      before.description == after.description.value &&
      _sameSecond(before.publishedAt, after.publishedAt.value) &&
      before.durationMs == after.durationMs.value &&
      before.imageUrl == after.imageUrl.value &&
      before.link == after.link.value;

  /// Dates are stored to the second.
  static bool _sameSecond(DateTime? a, DateTime? b) =>
      _seconds(a) == _seconds(b);

  static int? _seconds(DateTime? date) =>
      date == null ? null : date.millisecondsSinceEpoch ~/ 1000;

  /// Forgets a feed and its episodes (unsubscribed, or browsed only).
  Future<void> forget(Uri feedUrl) => forgetAll([feedUrl]);

  Future<void> forgetAll(Iterable<Uri> feedUrls) =>
      _stored.forgetFeeds(feedUrls);

  /// Its page is open: the episodes stored so far are no longer new.
  Future<void> markSeen(Uri feedUrl) =>
      (_db.update(_db.podcasts)
            ..where((p) => p.feedUrl.equals(feedUrl.toString())))
          .write(PodcastsCompanion(seenAt: Value(_clock())));

  /// The stored feed, or null when never read.
  Future<PodcastFeed?> read(Uri feedUrl) => _stored.read(feedUrl);

  @override
  Future<void> refresh(Podcast podcast, {bool force = false}) async {
    if (!force && !await _isStale(podcast.feedUrl, openMaxAge)) return;
    return _refresh(podcast);
  }

  /// Refreshes every one of [podcasts], whatever their age (a pull on the
  /// podcast list), [concurrency] at a time. Failures are logged.
  Future<void> refreshAll(Iterable<Podcast> podcasts) =>
      _refreshEach(podcasts.toList());

  /// Refreshes those of [podcasts] older than [startMaxAge], [concurrency]
  /// at a time. Failures are logged, not thrown: the others carry on.
  Future<void> refreshStale(Iterable<Podcast> podcasts) async => _refreshEach([
    for (final podcast in podcasts)
      if (await _isStale(podcast.feedUrl, startMaxAge)) podcast,
  ]);

  /// Every stored feed URL.
  Future<List<Uri>> storedFeeds() async => [
    for (final row in await _db.select(_db.podcasts).get())
      Uri.parse(row.feedUrl),
  ];

  @override
  Stream<PodcastFeed?> watch(Podcast podcast) => _stored.watch(podcast.feedUrl);

  /// Started and unplayed episodes, by podcast: every stored podcast, the
  /// device folder's included (see [StoredFeeds.watchCounts]).
  Stream<Map<Uri, ListeningCounts>> watchCounts() => _stored.watchCounts();

  /// The latest episodes of the subscriptions (see
  /// [StoredFeeds.watchLatest]).
  Stream<List<PodcastEpisode>> watchLatest() => _stored.watchLatest();

  @override
  Stream<PodcastStats> watchStats(Podcast podcast) =>
      _stored.watchStats(podcast.feedUrl);

  Future<void> _fetchAndMerge(Podcast known) async {
    final url = known.feedUrl.toString();
    final stored = await (_db.select(
      _db.podcasts,
    )..where((p) => p.feedUrl.equals(url))).getSingleOrNull();
    final result = await _fetcher.fetchFeed(
      known.feedUrl,
      etag: stored?.etag,
      lastModified: stored?.lastModified,
    );
    final now = _clock();
    switch (result) {
      case FeedNotModified() when stored != null:
        await (_db.update(_db.podcasts)..where((p) => p.feedUrl.equals(url)))
            .write(PodcastsCompanion(fetchedAt: Value(now)));
      case FeedNotModified():
        // No validators were sent: a 304 makes no sense.
        throw const FeedException('Unexpected "not modified"');
      case final FeedFetched fetched:
        await _merge(known, stored, fetched, now);
    }
  }

  /// Which of [keys] have listening progress, a download, or a place in
  /// the queue or the player.
  Future<Set<String>> _inUse(Iterable<String> keys) async {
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
          variables: [for (final key in list) Variable<String>(key)],
        )
        .get();
    return {for (final row in rows) row.read<String>('k')};
  }

  Future<bool> _isStale(Uri feedUrl, Duration maxAge) async {
    final row =
        await (_db.selectOnly(_db.podcasts)
              ..addColumns([_db.podcasts.fetchedAt])
              ..where(_db.podcasts.feedUrl.equals(feedUrl.toString())))
            .getSingleOrNull();
    final fetchedAt = row?.read(_db.podcasts.fetchedAt);
    return fetchedAt == null || _clock().difference(fetchedAt) >= maxAge;
  }

  Future<void> _merge(
    Podcast known,
    PodcastRow? stored,
    FeedFetched fetched,
    DateTime now,
  ) async {
    final url = known.feedUrl.toString();
    final feed = fetched.feed;
    await _db.transaction(() async {
      final existing = {
        for (final row in await (_db.select(
          _db.episodes,
        )..where((e) => e.feedUrl.equals(url))).get())
          row.episodeKey: row,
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
        if (before == null ||
            before.removedAt != null ||
            !_sameContent(before, row)) {
          changed = true;
        }
        rows.add(row);
      }
      // One statement prepared once, not a round trip per episode.
      await _db.batch(
        (batch) => batch.insertAllOnConflictUpdate(_db.episodes, rows),
      );

      // Gone from the feed: kept while in use, deleted when not.
      if (existing.isNotEmpty) {
        changed = true;
        final inUse = await _inUse(existing.keys);
        final keep = [
          for (final row in existing.values)
            if (inUse.contains(row.episodeKey) && row.removedAt == null)
              row.episodeKey,
        ];
        final drop = [
          for (final key in existing.keys)
            if (!inUse.contains(key)) key,
        ];
        if (keep.isNotEmpty) {
          await (_db.update(_db.episodes)
                ..where((e) => e.episodeKey.isIn(keep)))
              .write(EpisodesCompanion(removedAt: Value(now)));
        }
        if (drop.isNotEmpty) {
          await (_db.delete(
            _db.episodes,
          )..where((e) => e.episodeKey.isIn(drop))).go();
        }
      }

      final podcast = feed.podcast;
      await _db
          .into(_db.podcasts)
          .insertOnConflictUpdate(
            PodcastsCompanion.insert(
              // A feed without artwork keeps the directory's.
              artworkUrl: Value(
                podcast.artworkUrl?.toString() ?? stored?.artworkUrl,
              ),
              author: Value(podcast.author),
              changedAt: Value(changed ? now : stored?.changedAt),
              description: Value(podcast.description),
              etag: Value(fetched.etag),
              feedUrl: url,
              fetchedAt: Value(now),
              itunesId: Value(known.itunesId ?? stored?.itunesId),
              lastModified: Value(fetched.lastModified),
              link: Value(podcast.link?.toString()),
              podcastIndexId: Value(known.id ?? stored?.podcastIndexId),
              // First read: what it has isn't new.
              seenAt: stored == null ? Value(now) : const Value.absent(),
              title: podcast.title,
            ),
          );
    });
  }

  Future<void> _refresh(Podcast podcast) {
    final url = podcast.feedUrl;
    // A block body: `remove` returns this very future, and `whenComplete`
    // would wait for it, forever.
    return _inFlight[url] ??= _fetchAndMerge(podcast).whenComplete(() {
      _inFlight.remove(url);
    });
  }

  Future<void> _refreshEach(List<Podcast> podcasts) async {
    final pending = podcasts.iterator;
    Future<void> worker() async {
      while (pending.moveNext()) {
        final podcast = pending.current;
        try {
          await _refresh(podcast);
        } on Exception catch (e) {
          debugPrint('Refresh of ${podcast.title} failed: $e');
        }
      }
    }

    await Future.wait([for (var i = 0; i < concurrency; i++) worker()]);
  }
}
