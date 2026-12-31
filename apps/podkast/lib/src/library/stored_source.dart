/// The one way to refresh a podcast, online or of the device: see
/// [StoredSource].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../data/episode_source.dart';
import '../data/rss_feed.dart';
import '../models/addresses.dart';
import '../models/podcast.dart';
import 'artworks.dart';
import 'freshness.dart';
import 'podcast_stats.dart';
import 'stored_feeds.dart';

/// Pages read the database. A refresh reads the source again when it is stale,
/// then checks the artwork. Only [readSource] depends on the source.
mixin StoredSource implements EpisodeSource {
  /// Null: no artwork is checked (tests).
  @protected
  Artworks? get artworks;

  /// Opening a podcast's page refreshes it when older than this.
  Duration get openMaxAge;

  @protected
  StoredFeeds get stored;

  @protected
  DateTime now();

  /// Reads the podcast from its source and stores it, with the date.
  @protected
  Future<Result<void, RefreshFailure>> readSource(
    Podcast podcast, {
    required bool force,
  });

  @override
  Future<Result<void, RefreshFailure>> refresh(
    Podcast podcast, {
    bool force = false,
  }) async {
    if (!force && !await isFeedStale(podcast.feedUrl, openMaxAge)) {
      return const Ok(null);
    }
    return readSource(podcast, force: force);
  }

  @override
  Stream<PodcastFeed?> watch(Podcast podcast) {
    return stored.watch(podcast.feedUrl);
  }

  @override
  Stream<PodcastStats> watchStats(Podcast podcast) {
    return stored.watchStats(podcast.feedUrl);
  }

  /// Checks the artworks of [feedUrls], without waiting: they show after the
  /// episodes. With [force], whatever the age of their copies.
  @protected
  Future<void> checkArtworks(
    Iterable<FeedUrl> feedUrls, {
    required bool force,
  }) async {
    final artworks = this.artworks;
    if (artworks == null) return;
    for (final url in await stored.artworksOf(feedUrls)) {
      unawaited(artworks.refresh(url, force: force));
    }
  }

  @protected
  Future<bool> isFeedStale(
    FeedUrl feedUrl,
    Duration maxAge,
  ) async {
    return isStale(
      await stored.fetchedAt(feedUrl),
      maxAge,
      now: now(),
    );
  }
}
