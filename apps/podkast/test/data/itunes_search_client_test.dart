import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/data/itunes_search_client.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:shared_result/testing.dart';

import '../support/fixtures.dart';

void main() {
  test(
    'searches French podcasts and maps the results',
    () async {
      late Uri sent;
      final client = ItunesSearchClient(
        httpClient: MockClient(
          (request) async {
            sent = request.url;
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(
                  {
                    'resultCount': 2,
                    'results': [
                      {
                        'collectionId': 1200361736,
                        'collectionName': 'Les Pieds sur terre',
                        'artistName': 'France Culture',
                        'feedUrl': 'https://radiofrance-podcast.net/podcast09/rss_10078.xml',
                        'artworkUrl100': 'https://example.com/100.jpg',
                        'artworkUrl600': 'https://example.com/600.jpg',
                        'trackCount': 91,
                        'releaseDate': '2026-11-25T07:00:00Z',
                      },
                      // Apple lists some shows without their feed.
                      {'collectionId': 2, 'collectionName': 'No feed'},
                    ],
                  },
                ),
              ),
              200,
            );
          },
        ),
      );

      final podcasts = valueOf(await client.search('  pieds sur terre ', max: 500));

      expect(sent.host, 'itunes.apple.com');
      expect(
        sent.queryParameters,
        {
          'term': 'pieds sur terre',
          'media': 'podcast',
          'entity': 'podcast',
          'country': 'fr',
          'limit': '200',
        },
      );
      final podcast = podcasts.single;
      expect(podcast.itunesId, 1200361736);
      expect(podcast.title, 'Les Pieds sur terre');
      expect(podcast.author, 'France Culture');
      expect(
        podcast.feedUrl,
        Uri.parse('https://radiofrance-podcast.net/podcast09/rss_10078.xml'),
      );
      expect(
        podcast.artworkUrl,
        Uri.parse('https://example.com/600.jpg'),
      );
      expect(podcast.episodeCount, 91);
      expect(
        podcast.lastEpisodeAt,
        DateTime.utc(2026, 11, 25, 7),
      );
      expect(podcast.foundBy, {DirectorySource.apple});
    },
  );

  test(
    'blank search returns nothing without a request',
    () async {
      final client = ItunesSearchClient(
        httpClient: MockClient(
          (_) => fail('should not send a request'),
        ),
      );
      expect(
        valueOf(await client.search('  ')),
        isEmpty,
      );
    },
  );

  test(
    'the rate limit is a failure',
    () async {
      final client = ItunesSearchClient(
        httpClient: MockClient(
          (_) async => http.Response('', 403),
        ),
      );
      expect(
        failureOf(await client.search('x')),
        isStatus(403),
      );
    },
  );
}
