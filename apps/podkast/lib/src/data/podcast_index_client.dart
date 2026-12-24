import 'dart:collection';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:shared_app/app_version.dart';
import 'package:shared_http/http_client.dart';

import '../models/podcast.dart';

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

  int get episodeCount => _value.episodeCount;

  DateTime get lastEpisodeAt => _value.lastEpisodeAt;

  String get title => _value.title;
}

/// The results asked to each directory for a search. Podcast Index gives 60 at
/// most, measured: see design/podkast/feature/search.md.
const searchSize = 60;

/// Finds a podcast's Apple Podcasts id.
abstract interface class ItunesIdLookup {
  Future<int?> itunesIdFor(Podcast podcast);
}

/// Searches and browses a podcast directory.
abstract interface class PodcastDirectory {
  Future<List<Podcast>> search(String term, {int max});
  Future<List<Podcast>> trending({int max});
}

/// Results with a missing source: one directory failed. Shown but not cached,
/// so the next search asks both again.
class PartialResults extends UnmodifiableListView<Podcast> {
  PartialResults(super.source);
}

/// Minimal client for the Podcast Index API (v1.0).
/// Docs: https://podcastindex-org.github.io/docs-api/
class PodcastIndexClient implements PodcastDirectory, ItunesIdLookup {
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
      utf8.encode(credentials.apiKey + credentials.apiSecret + epoch),
    );
    return {
      'User-Agent': userAgent,
      'X-Auth-Key': credentials.apiKey,
      'X-Auth-Date': epoch,
      'Authorization': hash.toString(),
    };
  }

  void close() => _http.close();

  /// The Apple id that Podcast Index has for [podcast]. The podcasts saved
  /// before the app kept the ids need it.
  @override
  Future<int?> itunesIdFor(Podcast podcast) async {
    final body = await switch (podcast.id) {
      final id? => _get('podcasts/byfeedid', {'id': '$id'}),
      null => _get('podcasts/byfeedurl', {'url': podcast.feedUrl.toString()}),
    };
    return switch (body['feed']) {
      {'itunesId': final int id} when id > 0 => id,
      _ => null,
    };
  }

  /// Searches podcasts by title, author or owner.
  @override
  Future<List<Podcast>> search(String term, {int max = searchSize}) async {
    final query = term.trim();
    if (query.isEmpty) return const [];
    final body = await _get('search/byterm', {'q': query, 'max': '$max'});
    return _feeds(body);
  }

  /// Podcasts currently trending in the index.
  @override
  Future<List<Podcast>> trending({int max = 30}) async {
    final body = await _get('podcasts/trending', {'max': '$max'});
    return _feeds(body);
  }

  List<Podcast> _feeds(Map<String, dynamic> body) {
    final feeds = body['feeds'] as List<dynamic>? ?? const [];
    return withoutCopies([
      for (final feed in feeds.cast<Map<String, dynamic>>())
        if (feed['url'] is String) Podcast.fromPodcastIndex(feed),
    ]);
  }

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> queryParameters,
  ) async {
    final credentials = _credentials();
    if (credentials == null || !credentials.isConfigured) {
      throw const PodcastIndexKeyMissing();
    }

    final uri = _baseUrl
        .resolve(path)
        .replace(queryParameters: queryParameters);
    final response = await _http.get(uri, headers: authHeaders(credentials));

    if (response.statusCode != 200) {
      throw PodcastIndexException(
        response.reasonPhrase ?? 'Request failed',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const PodcastIndexException('Unexpected response format');
    }
    if (decoded['status'] == 'false' || decoded['status'] == false) {
      throw PodcastIndexException(
        decoded['description'] as String? ?? 'Request rejected',
      );
    }
    return decoded;
  }
}

/// Credentials for https://api.podcastindex.org. The user enters them in the
/// settings (`PodcastIndexKeyStore`): no secret is in the app.
class PodcastIndexCredentials {
  const PodcastIndexCredentials({
    required this.apiKey,
    required this.apiSecret,
  });

  final String apiKey;
  final String apiSecret;

  bool get isConfigured => apiKey.isNotEmpty && apiSecret.isNotEmpty;
}

class PodcastIndexException implements Exception {
  const PodcastIndexException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => statusCode == null
      ? 'PodcastIndexException: $message'
      : 'PodcastIndexException($statusCode): $message';
}

/// The user has not entered the key: no request is sent.
class PodcastIndexKeyMissing extends PodcastIndexException {
  const PodcastIndexKeyMissing()
    : super('Add your Podcast Index key in the settings.');
}
