/// One-shot data step of the 8 → 9 migration: subscriptions held a JSON
/// copy of their podcast; from 9 they read its [Schema9] `podcasts` row.
library;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../../models/addresses.dart';
import '../../models/podcast.dart';
import '../../models/stored_copy.dart';
import '../database.steps.dart';

/// Adds or completes a row for each subscribed podcast before the JSON goes.
/// Uses version 9 shapes, so later versions do not break it.
class SubscriptionsImporter {
  SubscriptionsImporter({
    required this._db,
    required this._schema,
  });

  final GeneratedDatabase _db;
  final Schema9 _schema;

  Future<void> run() async {
    final rows = await _db.customSelect('SELECT feed_url, podcast_json FROM subscriptions').get();
    for (final row in rows) {
      final url = row.read<String>('feed_url');
      switch (Podcast.decode(row.read<String>('podcast_json'))) {
        case Err(:final failure):
          await _keepTitleOnly(url, failure);
        case Ok(value: final podcast):
          await _keep(url, podcast);
      }
    }
  }

  Future<void> _keep(
    String url,
    Podcast podcast,
  ) async {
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
    await _db.customStatement(
      'UPDATE podcasts SET '
      'artwork_url = COALESCE(artwork_url, ?), '
      'link = COALESCE(link, ?), '
      'podcast_index_id = COALESCE(podcast_index_id, ?), '
      'itunes_id = COALESCE(itunes_id, ?) '
      'WHERE feed_url = ?',
      [
        podcast.artworkUrl?.toString(),
        podcast.link?.toString(),
        podcast.id?.value,
        podcast.itunesId?.value,
        url,
      ],
    );
  }

  Future<void> _keepTitleOnly(
    String url,
    UnreadableCopy failure,
  ) async {
    debugPrint('Migration 9: $url: unreadable copy, title only: $failure');
    final feedUrl = FeedUrl.tryParse(url);
    if (feedUrl == null) return;
    await _keep(
      url,
      Podcast(feedUrl: feedUrl, title: url),
    );
  }
}
