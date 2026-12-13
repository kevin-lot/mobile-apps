/// One-shot data step of the 6 → 7 migration: JSON copies become [Schema7]
/// `episodes` and `podcasts` rows.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../models/episode.dart';
import '../../models/podcast.dart';
import '../../models/podcast_episode.dart';
import '../database.steps.dart';

/// Adds a row for each copied episode and podcast before the JSON goes. Uses
/// version 7 shapes, so later versions do not break it.
class JsonCopiesImporter {
  JsonCopiesImporter(this._db, this._schema, {required this.now});

  /// Seconds since 1970: when the added episodes were "first seen".
  final int now;

  final GeneratedDatabase _db;
  final Schema7 _schema;

  /// Unreadable: its row stays without an episode, skipped on load.
  static void _skip(Object error) =>
      debugPrint('Migration 7: skipping a copy: $error');

  Future<void> run() async {
    final copies = await _db
        .customSelect(
          'SELECT podcast_json, episode_json FROM queue_items '
          'UNION ALL SELECT podcast_json, episode_json FROM current_episode '
          'UNION ALL SELECT podcast_json, episode_json FROM downloads',
        )
        .get();
    for (final row in copies) {
      try {
        final podcast = Podcast.fromJson(
          jsonDecode(row.read<String>('podcast_json')) as Map<String, Object?>,
        );
        final episode = Episode.fromJson(
          jsonDecode(row.read<String>('episode_json')) as Map<String, Object?>,
        );
        await _keep(podcast, episode);
      } on FormatException catch (e) {
        _skip(e);
      } on TypeError catch (e) {
        // Valid JSON, not an episode's or a podcast's shape.
        _skip(e);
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
            'podcast_index_id': Variable(podcast.id),
            'itunes_id': Variable(podcast.itunesId),
          }),
          mode: InsertMode.insertOrIgnore,
        );
    await _db
        .into(_schema.episodes)
        .insert(
          RawValuesInsertable({
            'episode_key': Variable(EpisodeKey(podcast.feedUrl, episode.guid)),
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
            'feed_order': const Variable(0),
            'first_seen_at': Variable(now),
          }),
          mode: InsertMode.insertOrIgnore,
        );
  }
}
