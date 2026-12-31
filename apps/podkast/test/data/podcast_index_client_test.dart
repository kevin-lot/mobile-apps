import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/data/podcast_index_client.dart';
import 'package:podkast/src/data/podcast_index_credentials.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:shared_result/testing.dart';

import '../support/fixtures.dart';

final _credentials = PodcastIndexCredentials(
  apiKey: PodcastIndexKey.tryParse('key') ?? (throw StateError('This key is correct')),
  apiSecret: PodcastIndexSecret.tryParse('secret') ?? (throw StateError('This secret is correct')),
);
final _now = DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000);

void main() {
  test(
    'auth headers follow the Podcast Index scheme',
    () {
      final headers = _client((_) async => _json({})).authHeaders(_credentials);

      expect(headers['X-Auth-Key'], 'key');
      expect(headers['X-Auth-Date'], '1700000000');
      // sha1("key" + "secret" + "1700000000")
      expect(
        headers['Authorization'],
        'abaf71c02050c31e4d4e6b08c1625173af0445ba',
      );
      expect(headers['User-Agent'], isNotEmpty);
    },
  );

  test(
    'search calls search/byterm and maps feeds',
    () async {
      late http.Request sent;
      final client = _client((request) async {
        sent = request;
        return _json({
          'status': 'true',
          'feeds': [
            {
              'id': 920666,
              'title': 'Podcasting 2.0',
              'url': 'https://mp3s.nashownotes.com/pc20rss.xml',
              'author': 'Adam Curry & Dave Jones',
              'artwork': '',
              'image': 'https://example.com/art.png',
              'description': 'The official podcast',
              'episodeCount': 91,
              'newestItemPubdate': 1795820403,
            },
            {'id': 1, 'title': 'Broken entry without url'},
          ],
        });
      });

      final podcasts = valueOf(await client.search('  podcasting 2.0 '));

      expect(sent.url.path, '/api/1.0/search/byterm');
      expect(
        sent.url.queryParameters['max'],
        '$searchSize',
      );
      expect(
        sent.url.queryParameters['q'],
        'podcasting 2.0',
      );
      expect(sent.headers['X-Auth-Key'], 'key');
      expect(podcasts, hasLength(1));
      final podcast = podcasts.single;
      expect(podcast.id, 920666);
      expect(podcast.title, 'Podcasting 2.0');
      expect(
        podcast.feedUrl,
        Uri.parse('https://mp3s.nashownotes.com/pc20rss.xml'),
      );
      expect(
        podcast.author,
        'Adam Curry & Dave Jones',
      );
      // Empty `artwork` falls back to `image`.
      expect(
        podcast.artworkUrl,
        Uri.parse('https://example.com/art.png'),
      );
      expect(podcast.episodeCount, 91);
      expect(
        podcast.lastEpisodeAt,
        DateTime.fromMillisecondsSinceEpoch(1795820403000, isUtc: true),
      );
      expect(
        podcast.foundBy,
        {DirectorySource.podcastIndex},
      );
    },
  );

  group(
    'copies of a show under several feed URLs',
    () {
      final last = DateTime.utc(2026, 11, 25);
      Podcast feed(
        String url, {
        int? count = 91,
        ItunesId? itunesId,
        DateTime? lastEpisode,
        String title = 'Les pieds sur terre',
      }) {
        return Podcast(
          episodeCount: count,
          feedUrl: FeedUrl(Uri.parse(url)),
          itunesId: itunesId,
          lastEpisodeAt: lastEpisode ?? last,
          title: title,
        );
      }

      test(
        'same title, episode count and last episode: one, the first, '
        'with an Apple id found on a copy',
        () {
          final kept = PodcastIndexClient.withoutCopies([
            feed('https://rf.net/a'),
            feed(
              'https://rf.net/b',
              itunesId: ItunesId(7),
              title: 'Les Pieds sur terre ',
            ),
          ]);
          expect(
            kept.single.feedUrl,
            Uri.parse('https://rf.net/a'),
          );
          expect(kept.single.itunesId, 7);
        },
      );

      test(
        'told apart by any of them, or unknown: all stay',
        () {
          final kept = PodcastIndexClient.withoutCopies([
            feed('https://rf.net/a'),
            feed('https://rf.net/b', count: 750),
            feed(
              'https://rf.net/c',
              lastEpisode: DateTime.utc(2025),
            ),
            feed(
              'https://rf.net/d',
              title: 'Affaires sensibles',
            ),
            feed('https://rf.net/e', count: null),
            feed('https://rf.net/f', count: null),
          ]);
          expect(kept, hasLength(6));
        },
      );
    },
  );

  test(
    'trending calls podcasts/trending',
    () async {
      late Uri url;
      final client = _client((request) async {
        url = request.url;
        return _json({'status': 'true', 'feeds': <Object>[]});
      });

      expect(
        valueOf(await client.trending(max: 10)),
        isEmpty,
      );
      expect(url.path, '/api/1.0/podcasts/trending');
      expect(url.queryParameters['max'], '10');
    },
  );

  test(
    'blank search returns nothing without a request',
    () async {
      final client = _client((_) => fail('should not send a request'));
      expect(
        valueOf(await client.search('   ')),
        isEmpty,
      );
    },
  );

  test(
    'a refused key gives its status',
    () async {
      final client = _client((_) async => http.Response('nope', 401));
      expect(
        failureOf(await client.search('x')),
        isStatus(401),
      );
    },
  );

  test(
    'without a key, it fails before any request',
    () async {
      final client = PodcastIndexClient(
        credentials: () => null,
        httpClient: MockClient((_) => fail('should not send a request')),
      );
      expect(
        failureOf(await client.trending()),
        const NoPodcastIndexKey(),
      );
    },
  );

  group(
    'itunesIdFor',
    () {
      test(
        'asks by feed id when known',
        () async {
          late Uri asked;
          final client = _client((request) async {
            asked = request.url;
            return _json({
              'status': 'true',
              'feed': {'id': 7, 'itunesId': 1200361736},
            });
          });
          final id = await client.itunesIdFor(
            Podcast(
              feedUrl: FeedUrl(Uri.parse('https://x/f.xml')),
              id: PodcastIndexId(7),
              title: 'T',
            ),
          );
          expect(valueOf(id), 1200361736);
          expect(
            asked.path,
            endsWith('podcasts/byfeedid'),
          );
          expect(asked.queryParameters['id'], '7');
        },
      );

      test(
        'without a feed id, by feed URL; no or zero id means none',
        () async {
          late Uri asked;
          final client = _client((request) async {
            asked = request.url;
            return _json({
              'status': 'true',
              'feed': {'itunesId': 0},
            });
          });
          final id = await client.itunesIdFor(
            Podcast(
              feedUrl: FeedUrl(Uri.parse('https://x/f.xml')),
              title: 'T',
            ),
          );
          expect(valueOf(id), isNull);
          expect(
            asked.path,
            endsWith('podcasts/byfeedurl'),
          );
          expect(
            asked.queryParameters['url'],
            'https://x/f.xml',
          );
        },
      );
    },
  );

  test(
    'lists: only a feed with an id is in the directory',
    () async {
      late Uri asked;
      Future<bool> lists(Object? feed) async {
        return valueOf(
          await _client((request) async {
            asked = request.url;
            return _json({'status': 'true', 'feed': feed});
          }).lists(FeedUrl(Uri.parse('https://x/f.xml'))),
        );
      }

      expect(await lists({'id': 7}), isTrue);
      expect(
        asked.path,
        endsWith('podcasts/byfeedurl'),
      );
      expect(
        asked.queryParameters['url'],
        'https://x/f.xml',
      );
      expect(await lists(<Object>[]), isFalse);
      expect(await lists(null), isFalse);
    },
  );

  test(
    'feeds keep their Apple id',
    () {
      final podcast = Podcast.fromPodcastIndex({
        'url': 'https://x/f.xml',
        'title': 'T',
        'itunesId': 42,
      });
      expect(podcast?.itunesId, 42);
      final copy = Podcast.decode(jsonEncode(podcast?.toJson()));
      expect(valueOf(copy).itunesId, 42);
    },
  );
}

PodcastIndexClient _client(MockClientHandler handler) {
  return PodcastIndexClient(
    clock: () => _now,
    credentials: () => _credentials,
    httpClient: MockClient(handler),
  );
}

http.Response _json(
  Object body, [
  int status = 200,
]) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}
