import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

import '../models/podcast.dart';
import 'country_code.dart';
import 'podcast_index_client.dart' show searchSize;
import 'source_failure.dart';

/// Searches Apple Podcasts: no key, ranked by popularity, about 20 requests a
/// minute. Docs: https://performance-partners.apple.com/search-api
abstract interface class PodcastSearch {
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max,
  });
}

class ItunesSearchClient implements PodcastSearch {
  ItunesSearchClient({
    this.country = CountryCode.france,
    http.Client? httpClient,
  }) : _http = httpClient ?? newHttpClient();

  /// The storefront searched: rankings differ from one country to the next.
  final CountryCode country;

  final http.Client _http;

  void close() {
    _http.close();
  }

  @override
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max = searchSize,
  }) async {
    final query = term.trim();
    if (query.isEmpty) return const Ok([]);
    final body = await bodyOf(
      _http.get(
        Uri.https(
          'itunes.apple.com',
          '/search',
          {
            'term': query,
            'media': 'podcast',
            'entity': 'podcast',
            'country': country.value,
            // The maximum of its docs. Measured: it gives about 100 at most.
            'limit': '${max.clamp(1, 200)}',
          },
        ),
      ),
    );
    return body
        .andThen(jsonOf)
        .map(
          (json) => switch (json) {
            {'results': final List<Object?> results} => [
              for (final result in results)
                if (result is Map<String, dynamic>) ?Podcast.fromItunes(result),
            ],
            _ => const [],
          },
        );
  }
}
