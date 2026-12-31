import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';

import '../data/country_code.dart';
import '../data/podcast_index_client.dart';
import '../data/source_failure.dart';
import '../db/database.dart';
import '../library/freshness.dart';
import '../models/ids.dart';
import '../models/podcast.dart';

/// Reads a podcast's rating from Apple.
abstract interface class AppleRatingSource {
  /// Null when the podcast has no ratings.
  Future<Result<AppleRating?, SourceFailure>> ratingFor(ItunesId itunesId);
}

/// Apple has no ratings API: its public podcast page holds them. The format is
/// not official: when it changes, no rating shows.
class ApplePodcastsPage implements AppleRatingSource {
  ApplePodcastsPage({
    this.country = CountryCode.france,
    http.Client? httpClient,
  }) : _http = httpClient ?? newHttpClient();

  /// The storefront: ratings differ from one country to the next.
  final CountryCode country;

  final http.Client _http;

  @override
  Future<Result<AppleRating?, SourceFailure>> ratingFor(ItunesId itunesId) async {
    final page = await bodyOf(
      _http.get(
        Uri.https(
          'podcasts.apple.com',
          '/${country.value}/podcast/id${itunesId.value}',
        ),
        headers: const {'User-Agent': 'Mozilla/5.0 (Podkast)'},
      ),
    );
    return switch (page) {
      Err(failure: BadStatus(statusCode: StatusCode.notFound)) => const Ok(null),
      _ => page.map(
        (html) => parseAppleRating(
          utf8.decode(html, allowMalformed: true),
          itunesId,
        ),
      ),
    };
  }
}

/// A podcast's average rating on Apple Podcasts.
@immutable
class AppleRating {
  const AppleRating({
    required this.average,
    required this.count,
  });

  /// Out of 5.
  final double average;

  final int count;

  @override
  int get hashCode {
    return Object.hash(average, count);
  }

  @override
  String toString() {
    return 'AppleRating($average, $count)';
  }

  @override
  bool operator ==(Object other) {
    return other is AppleRating && other.average == average && other.count == count;
  }
}

/// Apple ratings of online podcasts, cached in the database for [maxAge].
class AppleRatings {
  AppleRatings({
    required this._db,
    required this._lookup,
    required this._source,
    DateTime Function()? clock,
    this.maxAge = MaxAge.appleRating,
  }) : _clock = clock ?? DateTime.now;

  final Duration maxAge;
  final DateTime Function() _clock;
  final AppDatabase _db;
  final ItunesIdLookup _lookup;
  final AppleRatingSource _source;

  static AppleRating? _ratingOf(AppleRatingRow? row) {
    return switch (row) {
      AppleRatingRow(:final average?, :final count?) => AppleRating(average: average, count: count),
      _ => null,
    };
  }

  /// The rating of [podcast], or null (none, local podcast, offline with
  /// nothing cached).
  Future<AppleRating?> ratingFor(Podcast podcast) async {
    if (podcast.feedUrl.isFolder) return null;
    final key = podcast.feedUrl.toString();
    final cached = await (_db.select(_db.appleRatingCache)..where((r) => r.feedUrl.equals(key))).getSingleOrNull();
    if (!isStale(cached?.fetchedAt, maxAge, now: _clock())) {
      return _ratingOf(cached);
    }
    final id = switch (podcast.itunesId ?? ItunesId.tryParse(cached?.itunesId)) {
      final known? => Ok<ItunesId?, SourceFailure>(known),
      null => await _lookup.itunesIdFor(podcast),
    };
    final rating = switch (id) {
      Err(:final failure) => Err<AppleRating?, SourceFailure>(failure),
      Ok(value: final itunesId?) => await _source.ratingFor(itunesId),
      Ok() => const Ok<AppleRating?, SourceFailure>(null),
    };
    switch ((id, rating)) {
      case (Ok(value: final itunesId), Ok(value: final rating)):
        await _db
            .into(_db.appleRatingCache)
            .insertOnConflictUpdate(
              AppleRatingCacheCompanion.insert(
                average: Value(rating?.average),
                count: Value(rating?.count),
                feedUrl: key,
                fetchedAt: _clock(),
                itunesId: Value(itunesId?.value),
              ),
            );
        return rating;
      case (Err(:final failure), _) || (_, Err(:final failure)):
        // Offline, for example: keep the last known rating.
        debugPrint('Apple rating for ${podcast.title}: $failure');
        return _ratingOf(cached);
    }
  }
}

/// The rating of [itunesId] in an Apple Podcasts page (other shows on the
/// page have theirs too), or null.
@visibleForTesting
AppleRating? parseAppleRating(
  String html,
  ItunesId itunesId,
) {
  final match = RegExp(
    '"productId":"${itunesId.value}","ratingAverage":([0-9.]+),'
    '"totalNumberOfRatings":([0-9]+)',
  ).firstMatch(html);
  if (match == null) return null;
  final average = double.tryParse(match[1] ?? '');
  final count = int.tryParse(match[2] ?? '');
  if (average == null || count == null || count == 0) return null;
  return AppleRating(average: average, count: count);
}
