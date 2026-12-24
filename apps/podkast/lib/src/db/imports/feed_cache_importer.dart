/// One-shot data import of the 4 → 5 migration: feeds saved as XML
/// (`feed_cache`) become [Schema5] `podcasts` and `episodes` rows.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../../data/rss_feed.dart';
import '../../models/podcast_episode.dart';
import '../database.steps.dart';

/// The Podcast Index and Apple ids of a podcast, when known.
extension type const _PodcastIds._(({int? itunes, int? podcastIndex}) _value) {
  const _PodcastIds({required int? itunes, required int? podcastIndex})
    : this._((itunes: itunes, podcastIndex: podcastIndex));

  int? get itunes => _value.itunes;

  int? get podcastIndex => _value.podcastIndex;
}

/// Writes through the version-5 shapes, not the app's current tables, so
/// this step keeps working whatever later versions change.
class FeedCacheImporter {
  FeedCacheImporter(this._db, this._schema);

  final GeneratedDatabase _db;
  final Schema5 _schema;

  /// Imports every saved feed; returns how many. A copy that no longer
  /// parses is skipped: it's refetched on next open.
  Future<int> run() async {
    final ids = await _podcastIds();
    final saved = await _db
        .customSelect('SELECT feed_url, xml, fetched_at FROM feed_cache')
        .get();
    var imported = 0;
    for (final row in saved) {
      final url = row.read<String>('feed_url');
      final fetchedAt = row.read<int>('fetched_at'); // Seconds.
      final xml = row.read<String>('xml');
      switch (parseRssFeed(xml, feedUrl: Uri.parse(url))) {
        case Err(:final failure):
          debugPrint('Feed import: skipping $url: $failure');
        case Ok(value: final feed):
          await _insert(url, feed, fetchedAt, ids[url]);
          imported++;
      }
    }
    return imported;
  }

  Future<void> _insert(
    String url,
    PodcastFeed feed,
    int fetchedAt,
    _PodcastIds? ids,
  ) async {
    final podcast = feed.podcast;
    await _db
        .into(_schema.podcasts)
        .insert(
          RawValuesInsertable({
            'feed_url': Variable(url),
            'title': Variable(podcast.title),
            'author': Variable(podcast.author),
            'description': Variable(podcast.description),
            'artwork_url': Variable(podcast.artworkUrl?.toString()),
            'link': Variable(podcast.link?.toString()),
            'podcast_index_id': Variable(ids?.podcastIndex),
            'itunes_id': Variable(ids?.itunes),
            // No validators yet: the first refresh is a full fetch.
            'fetched_at': Variable(fetchedAt),
            'changed_at': Variable(fetchedAt),
          }),
          mode: InsertMode.insertOrReplace,
        );
    for (final (order, episode) in feed.episodes.indexed) {
      await _db
          .into(_schema.episodes)
          .insert(
            RawValuesInsertable({
              'episode_key': Variable(EpisodeKey(Uri.parse(url), episode.guid)),
              'feed_url': Variable(url),
              'guid': Variable(episode.guid),
              'title': Variable(episode.title),
              'audio_url': Variable(episode.audioUrl.toString()),
              'mime_type': Variable(episode.mimeType),
              'size_in_bytes': Variable(episode.sizeInBytes),
              'description': Variable(episode.description),
              'published_at': Variable(switch (episode.publishedAt) {
                final date? => date.millisecondsSinceEpoch ~/ 1000,
                null => null,
              }),
              'duration_ms': Variable(episode.duration?.inMilliseconds),
              'image_url': Variable(episode.imageUrl?.toString()),
              'link': Variable(episode.link?.toString()),
              'feed_order': Variable(order),
              // When it was first seen isn't known: when it was saved.
              'first_seen_at': Variable(fetchedAt),
            }),
            mode: InsertMode.insertOrReplace,
          );
    }
  }

  /// Podcast Index and Apple ids known from the subscriptions.
  Future<Map<String, _PodcastIds>> _podcastIds() async {
    final rows = await _db
        .customSelect('SELECT feed_url, podcast_json FROM subscriptions')
        .get();
    return {
      for (final row in rows)
        row.read<String>('feed_url'): switch (jsonDecode(
          row.read<String>('podcast_json'),
        )) {
          {'id': final int? id, 'itunesId': final int? itunes} => _PodcastIds(
            itunes: itunes,
            podcastIndex: id,
          ),
          {'id': final int? id} => _PodcastIds(itunes: null, podcastIndex: id),
          _ => _PodcastIds(itunes: null, podcastIndex: null),
        },
    };
  }
}
