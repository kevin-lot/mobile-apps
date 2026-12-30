/// One-shot data step of the 6 → 7 migration: JSON copies become [Schema7]
/// `episodes` and `podcasts` rows.
library;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../../models/episode.dart';
import '../../models/podcast.dart';
import '../../models/podcast_episode.dart';
import '../database.steps.dart';

/// Adds a row for each copied episode and podcast before the JSON goes. Uses
/// version 7 shapes, so later versions do not break it.
class JsonCopiesImporter {
  JsonCopiesImporter({
    required this.now,
    required this._db,
    required this._schema,
  });

  /// Seconds since 1970: when the added episodes were "first seen".
  final int now;

  final GeneratedDatabase _db;
  final Schema7 _schema;

  Future<void> run() async {
    final copies = await _db
        .customSelect(
          'SELECT podcast_json, episode_json FROM queue_items '
          'UNION ALL SELECT podcast_json, episode_json FROM current_episode '
          'UNION ALL SELECT podcast_json, episode_json FROM downloads',
        )
        .get();
    for (final row in copies) {
      final copy = Podcast.decode(row.read<String>('podcast_json')).andThen(
        (podcast) =>
            Episode.decode(row.read<String>('episode_json'))
                .map((episode) => PodcastEpisode(podcast, episode)),
      );
      switch (copy) {
        case Err(:final failure):
          // Its row stays without an episode, skipped on load.
          debugPrint('Migration 7: skipping a copy: $failure');
        case Ok(value: PodcastEpisode(:final podcast, :final episode)):
          await _keep(podcast, episode);
      }
    }
  }

  Future<void> _keep(Podcast podcast, Episode episode) async {
    final url = podcast.feedUrl.toString();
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
            'podcast_index_id': Variable(podcast.id?.value),
            'itunes_id': Variable(podcast.itunesId?.value),
          }),
          mode: InsertMode.insertOrIgnore,
        );
    await _db
        .into(_schema.episodes)
        .insert(
          RawValuesInsertable({
            'episode_key': Variable(
              EpisodeKey(podcast.feedUrl, episode.guid).value,
            ),
            'feed_url': Variable(url),
            'guid': Variable(episode.guid.value),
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
            'feed_order': const Variable(0),
            'first_seen_at': Variable(now),
          }),
          mode: InsertMode.insertOrIgnore,
        );
  }
}
