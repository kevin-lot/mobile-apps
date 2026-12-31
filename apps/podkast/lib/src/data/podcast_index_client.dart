import 'dart:collection';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:shared_app/app_version.dart';
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

import '../models/addresses.dart';
import '../models/ids.dart';
import '../models/podcast.dart';
import 'podcast_index_credentials.dart';
import 'source_failure.dart';

/// What the feeds of one show have in common.
extension type const _ShowKey._(
  ({int episodeCount, DateTime lastEpisodeAt, String title}) _value,
) {
  const _ShowKey({
    required int episodeCount,
    required DateTime lastEpisodeAt,
    required String title,
  }) : this._((
         episodeCount: episodeCount,
         lastEpisodeAt: lastEpisodeAt,
         title: title,
       ));

  int get episodeCount {
    return _value.episodeCount;
  }

  DateTime get lastEpisodeAt {
    return _value.lastEpisodeAt;
  }

  String get title {
    return _value.title;
  }
}

/// The results asked to each directory for a search. Podcast Index gives 60 at
/// most, measured: see design/podkast/feature/search.md.
const searchSize = 60;

/// Tells if a directory lists a feed.
abstract interface class FeedLookup {
  Future<Result<bool, SourceFailure>> lists(FeedUrl feed);
}

/// Finds a podcast's Apple Podcasts id.
abstract interface class ItunesIdLookup {
  Future<Result<ItunesId?, SourceFailure>> itunesIdFor(Podcast podcast);
}

/// Searches and browses a podcast directory.
abstract interface class PodcastDirectory {
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max,
  });
  Future<Result<List<Podcast>, SourceFailure>> trending({int max});
}

/// Results with a missing source: one directory failed. Shown but not cached,
/// so the next search asks both again.
class PartialResults extends UnmodifiableListView<Podcast> {
  PartialResults(super.source);
}

/// Minimal client for the Podcast Index API (v1.0).
/// Docs: https://podcastindex-org.github.io/docs-api/
class PodcastIndexClient implements PodcastDirectory, FeedLookup, ItunesIdLookup {
  /// [credentials] gives the key and secret of the moment: the user can
  /// enter or change them while the app runs.
  PodcastIndexClient({
    required this._credentials,
    DateTime Function()? clock,
    http.Client? httpClient,
  }) : _http = httpClient ?? newHttpClient(),
       _clock = clock ?? DateTime.now;

  /// Podcast hosts count downloads by it, and see the version.
  static const String userAgent = 'Podkast/$appVersion';

  static final Uri _baseUrl = Uri.https('api.podcastindex.org', '/api/1.0/');

  final DateTime Function() _clock;
  final PodcastIndexCredentials? Function() _credentials;
  final http.Client _http;

  /// Some shows have many feed URLs (Radio France). The same title, episode
  /// count and last episode make one show; other copies stay, for the user.
  @visibleForTesting
  static List<Podcast> withoutCopies(List<Podcast> podcasts) {
    final kept = <_ShowKey, int>{};
    final result = <Podcast>[];
    for (final podcast in podcasts) {
      final (count, last) = (podcast.episodeCount, podcast.lastEpisodeAt);
      if (count == null || last == null) {
        result.add(podcast);
        continue;
      }
      final key = _ShowKey(
        episodeCount: count,
        lastEpisodeAt: last,
        title: podcast.title.trim().toLowerCase(),
      );
      final at = kept[key];
      if (at == null) {
        kept[key] = result.length;
        result.add(podcast);
        continue;
      }
      if (result[at].itunesId == null && podcast.itunesId != null) {
        result[at] = result[at].foundAlsoAs(podcast);
      }
    }
    return result;
  }

  /// The Authorization is the lowercase hex SHA-1 of key, secret and time, so
  /// the secret itself is never sent.
  Map<String, String> authHeaders(PodcastIndexCredentials credentials) {
    final epoch = (_clock().millisecondsSinceEpoch ~/ 1000).toString();
    final hash = sha1.convert(
      utf8.encode('${credentials.apiKey.value}${credentials.apiSecret.value}$epoch'),
    );
    return {
      'User-Agent': userAgent,
      'X-Auth-Key': credentials.apiKey.value,
      'X-Auth-Date': epoch,
      'Authorization': hash.toString(),
    };
  }

  void close() {
    _http.close();
  }

  /// The Apple id that Podcast Index has for [podcast]. The podcasts saved
  /// before the app kept the ids need it.
  @override
  Future<Result<ItunesId?, SourceFailure>> itunesIdFor(Podcast podcast) async {
    final body = await switch (podcast.id) {
      final id? => _get(
        'podcasts/byfeedid',
        {'id': '${id.value}'},
      ),
      null => _get(
        'podcasts/byfeedurl',
        {'url': podcast.feedUrl.toString()},
      ),
    };
    return body.map(
      (body) => switch (body['feed']) {
        {'itunesId': final int id} => ItunesId.tryParse(id),
        _ => null,
      },
    );
  }

  @override
  Future<Result<bool, SourceFailure>> lists(FeedUrl feed) async {
    final body = await _get('podcasts/byfeedurl', {'url': '$feed'});
    return body.map(
      (body) => switch (body['feed']) {
        // With no feed, the answer has an empty list here.
        {'id': final int id} => PodcastIndexId.tryParse(id) != null,
        _ => false,
      },
    );
  }

  /// Searches podcasts by title, author or owner.
  @override
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max = searchSize,
  }) async {
    final query = term.trim();
    if (query.isEmpty) return const Ok([]);
    final body = await _get(
      'search/byterm',
      {'q': query, 'max': '$max'},
    );
    return body.map(_feeds);
  }

  /// Podcasts currently trending in the index.
  @override
  Future<Result<List<Podcast>, SourceFailure>> trending({int max = 30}) async {
    final body = await _get('podcasts/trending', {'max': '$max'});
    return body.map(_feeds);
  }

  List<Podcast> _feeds(Map<String, dynamic> body) {
    return withoutCopies([
      if (body['feeds'] case final List<Object?> feeds)
        for (final feed in feeds)
          if (feed is Map<String, dynamic>) ?Podcast.fromPodcastIndex(feed),
    ]);
  }

  Future<Result<Map<String, dynamic>, SourceFailure>> _get(
    String path,
    Map<String, String> queryParameters,
  ) async {
    final credentials = _credentials();
    if (credentials == null) return const Err(NoPodcastIndexKey());

    final uri = _baseUrl.resolve(path).replace(queryParameters: queryParameters);
    final body = await bodyOf(_http.get(uri, headers: authHeaders(credentials)));
    return body
        .andThen(jsonOf)
        .andThen(
          (json) => switch (json) {
            {'status': false || 'false', 'description': final String reason} => Err(RequestRejected(reason)),
            {'status': false || 'false'} => const Err(RequestRejected(null)),
            final Map<String, dynamic> answer => Ok(answer),
            _ => const Err(UnreadableAnswer('Not an object')),
          },
        );
  }
}
