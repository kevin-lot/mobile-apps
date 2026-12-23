import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';

import '../models/podcast.dart';
import 'podcast_index_client.dart' show searchSize;

/// Searches Apple Podcasts: no key, ranked by popularity, about 20 requests a
/// minute. Docs: https://performance-partners.apple.com/search-api
abstract interface class PodcastSearch {
  Future<List<Podcast>> search(String term, {int max});
}

class ItunesSearchClient implements PodcastSearch {
  ItunesSearchClient({this.country = 'fr', http.Client? httpClient})
    : _http = httpClient ?? newHttpClient();

  /// The storefront searched: rankings differ from one country to the next.
  final String country;

  final http.Client _http;

  void close() => _http.close();

  @override
  Future<List<Podcast>> search(String term, {int max = searchSize}) async {
    final query = term.trim();
    if (query.isEmpty) return const [];
    final response = await _http.get(
      Uri.https('itunes.apple.com', '/search', {
        'term': query,
        'media': 'podcast',
        'entity': 'podcast',
        'country': country,
        // The maximum of its docs. Measured: it gives about 100 at most.
        'limit': '${max.clamp(1, 200)}',
      }),
    );
    if (response.statusCode != 200) {
      throw http.ClientException(
        'iTunes search: HTTP ${response.statusCode}',
        response.request?.url,
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final results = switch (decoded) {
      {'results': final List<dynamic> results} => results,
      _ => const <dynamic>[],
    };
    return [
      for (final result in results.whereType<Map<String, dynamic>>())
        ?Podcast.fromItunes(result),
    ];
  }
}
