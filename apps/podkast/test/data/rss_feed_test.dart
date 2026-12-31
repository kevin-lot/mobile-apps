import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/data/episode_identity.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/chapter.dart';
import 'package:podkast/src/models/versions.dart';
import 'package:shared_http/http_client.dart';
import 'package:shared_result/testing.dart';

import '../support/fixtures.dart';

const _chapteredFeed = '''
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0"
     xmlns:podcast="https://podcastindex.org/namespace/1.0"
     xmlns:psc="http://podlove.org/simple-chapters">
  <channel>
    <title>Chaptered</title>
    <item>
      <title>Both</title>
      <guid>both</guid>
      <enclosure url="https://example.com/both.mp3" type="audio/mpeg"/>
      <podcast:chapters url="https://example.com/both.json" type="application/json+chapters"/>
      <psc:chapters version="1.2">
        <psc:chapter start="00:01:02.500" title="Second"/>
        <psc:chapter start="0" title="First" href="https://example.com"/>
        <psc:chapter start="1:00:00" title="Third"/>
        <psc:chapter start="soon" title="Broken"/>
        <psc:chapter start="2:00:00" title=" "/>
      </psc:chapters>
    </item>
    <item>
      <title>Old namespace, not JSON</title>
      <guid>other</guid>
      <enclosure url="https://example.com/other.mp3" type="audio/mpeg"/>
      <chapters xmlns="https://github.com/Podcastindex-org/podcast-namespace/blob/main/docs/1.0.md"
                url="https://example.com/other.html" type="text/html"/>
      <chapters xmlns="https://github.com/Podcastindex-org/podcast-namespace/blob/main/docs/1.0.md"
                url="https://example.com/other.json" type="application/json"/>
    </item>
    <item>
      <title>Local URL</title>
      <guid>local</guid>
      <enclosure url="https://example.com/local.mp3" type="audio/mpeg"/>
      <podcast:chapters url="file:///etc/passwd" type="application/json+chapters"/>
    </item>
  </channel>
</rss>
''';

const _feed = '''
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0"
     xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd"
     xmlns:content="http://purl.org/rss/1.0/modules/content/">
  <channel>
    <title>Example Show</title>
    <link>https://example.com</link>
    <description>A show about examples &amp; tests.</description>
    <itunes:author>Jane Doe</itunes:author>
    <itunes:image href="https://example.com/show.jpg"/>
    <item>
      <title>Episode 1</title>
      <guid isPermaLink="false">ep-1</guid>
      <pubDate>Mon, 02 Nov 2026 08:00:00 +0100</pubDate>
      <enclosure url="https://example.com/ep1.mp3" type="audio/mpeg" length="1234"/>
      <itunes:duration>01:02:03</itunes:duration>
      <description>Plain description</description>
      <content:encoded><![CDATA[<p>Rich <b>notes</b></p>]]></content:encoded>
    </item>
    <item>
      <title>Episode 2</title>
      <pubDate>Tue, 24 Nov 2026 10:30:00 GMT</pubDate>
      <enclosure url="https://example.com/ep2.mp3" type="audio/mpeg"/>
      <itunes:duration>1800</itunes:duration>
      <itunes:image href="https://example.com/ep2.jpg"/>
    </item>
    <item>
      <title>Trailer without audio</title>
    </item>
  </channel>
</rss>
''';

final _feedUrl = FeedUrl(
  Uri.parse(
    'https://example.com/feed.xml',
  ),
);

void main() {
  group(
    'chapters in a feed',
    () {
      final episodes = {
        for (final episode in valueOf(
          parseRssFeed(
            _chapteredFeed,
            feedUrl: _feedUrl,
          ),
        ).episodes)
          episode.guid: episode,
      };

      test(
        'Podlove chapters, in order, without the broken ones',
        () {
          expect(
            episodes['both']?.chapters,
            const [
              Chapter(start: Duration.zero, title: 'First'),
              Chapter(
                start: Duration(milliseconds: 500, seconds: 62),
                title: 'Second',
              ),
              Chapter(
                start: Duration(hours: 1),
                title: 'Third',
              ),
            ],
          );
          expect(episodes['other']?.chapters, isEmpty);
        },
      );

      test(
        'the Podcasting 2.0 chapters file, JSON only',
        () {
          expect(
            episodes['both']?.chaptersUrl,
            Uri.parse('https://example.com/both.json'),
          );
          expect(
            episodes['other']?.chaptersUrl,
            Uri.parse('https://example.com/other.json'),
          );
          expect(episodes, contains('local'));
          expect(episodes['local']?.chaptersUrl, isNull);
        },
      );
    },
  );

  group(
    'parseRssFeed',
    () {
      final feed = valueOf(parseRssFeed(_feed, feedUrl: _feedUrl));

      test(
        'reads channel metadata',
        () {
          final podcast = feed.podcast;
          expect(podcast.title, 'Example Show');
          expect(podcast.feedUrl, _feedUrl);
          expect(podcast.author, 'Jane Doe');
          expect(
            podcast.description,
            'A show about examples & tests.',
          );
          expect(
            podcast.artworkUrl,
            Uri.parse('https://example.com/show.jpg'),
          );
          expect(
            podcast.link,
            Uri.parse('https://example.com'),
          );
        },
      );

      test(
        'keeps playable episodes, newest first',
        () {
          expect(
            feed.episodes.map((e) => e.title),
            ['Episode 2', 'Episode 1'],
          );
        },
      );

      test(
        'reads episode fields',
        () {
          final ep1 = feed.episodes.last;
          expect(ep1.guid, 'ep-1');
          expect(
            ep1.audioUrl,
            Uri.parse('https://example.com/ep1.mp3'),
          );
          expect(ep1.mimeType, 'audio/mpeg');
          expect(ep1.sizeInBytes, 1234);
          expect(
            ep1.duration,
            const Duration(hours: 1, minutes: 2, seconds: 3),
          );
          expect(
            ep1.publishedAt,
            DateTime.utc(2026, 11, 2, 7),
          );
          expect(
            ep1.description,
            '<p>Rich <b>notes</b></p>',
          );
          expect(
            ep1.imageUrl,
            Uri.parse('https://example.com/show.jpg'),
          );
        },
      );

      test(
        'without a guid, a computed one from audio URL and date',
        () {
          final ep2 = feed.episodes.first;
          expect(
            ep2.guid,
            computedId(
              AudioUrl(Uri.parse('https://example.com/ep2.mp3')),
              ep2.publishedAt,
            ),
          );
          expect(
            ep2.imageUrl,
            Uri.parse('https://example.com/ep2.jpg'),
          );
          expect(
            ep2.duration,
            const Duration(minutes: 30),
          );
        },
      );

      test(
        'rejects invalid documents',
        () {
          expect(
            failureOf(
              parseRssFeed(
                '<html><body/></html>',
                feedUrl: _feedUrl,
              ),
            ),
            isA<UnreadableAnswer>(),
          );
          expect(
            failureOf(
              parseRssFeed(
                'not xml <',
                feedUrl: _feedUrl,
              ),
            ),
            isA<UnreadableAnswer>(),
          );
        },
      );
    },
  );

  test(
    'keeps only http and https URLs from a feed',
    () {
      final feed = valueOf(
        parseRssFeed(
          '''
<rss xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd"><channel>
  <title>Show</title>
  <itunes:image href="file:///home/user/secret.png"/>
  <item><title>Local</title><enclosure url="file:///etc/passwd"/></item>
  <item><title>Data</title><enclosure url="data:audio/mpeg;base64,AA"/></item>
  <item><title>Player protocol</title><enclosure url="ytdl://x"/></item>
  <item><title>Plain</title><enclosure url="http://example.com/a.mp3"/></item>
</channel></rss>''',
          feedUrl: _feedUrl,
        ),
      );

      expect(feed.podcast.artworkUrl, isNull);
      expect(
        feed.episodes.map((e) => e.title),
        ['Plain'],
      );
    },
  );

  group(
    'parseItunesDuration',
    () {
      test(
        'accepts HH:MM:SS, MM:SS and seconds',
        () {
          expect(
            parseItunesDuration('1:00:00'),
            const Duration(hours: 1),
          );
          expect(
            parseItunesDuration('42:05'),
            const Duration(minutes: 42, seconds: 5),
          );
          expect(
            parseItunesDuration('90'),
            const Duration(seconds: 90),
          );
          expect(
            parseItunesDuration('90.7'),
            const Duration(seconds: 90),
          );
        },
      );

      test(
        'rejects garbage',
        () {
          expect(parseItunesDuration(null), isNull);
          expect(parseItunesDuration('soon'), isNull);
          expect(parseItunesDuration('1:2:3:4'), isNull);
        },
      );

      test(
        'rejects NaN, Infinity and huge values, without throwing',
        () {
          for (final value in [
            'Infinity',
            'NaN',
            '1e300',
            '99999999999999999999',
            '3600001',
            '1000:00:01',
          ]) {
            expect(
              parseItunesDuration(value),
              isNull,
              reason: value,
            );
          }
          expect(
            parseItunesDuration('1000:00:00'),
            const Duration(hours: 1000),
          );
        },
      );
    },
  );

  test(
    'parseNormalPlayTime',
    () {
      expect(
        parseNormalPlayTime('01:02:03.250'),
        const Duration(
          hours: 1,
          milliseconds: 250,
          minutes: 2,
          seconds: 3,
        ),
      );
      expect(
        parseNormalPlayTime('2:03'),
        const Duration(minutes: 2, seconds: 3),
      );
      expect(
        parseNormalPlayTime('90.5'),
        const Duration(milliseconds: 500, seconds: 90),
      );
      for (final garbage in [
        null,
        '',
        'a:00',
        '1:2:3:4',
        '-5',
        '1:-2',
        'NaN',
        '9999999:00:00',
      ]) {
        expect(
          parseNormalPlayTime(garbage),
          isNull,
          reason: garbage,
        );
      }
    },
  );

  group(
    'parseRfc822Date',
    () {
      test(
        'handles offsets, named zones and missing parts',
        () {
          expect(
            parseRfc822Date('Tue, 24 Nov 2026 10:30:00 -0500'),
            DateTime.utc(2026, 11, 24, 15, 30),
          );
          expect(
            parseRfc822Date('24 Nov 2026 10:30 PST'),
            DateTime.utc(2026, 11, 24, 18, 30),
          );
          expect(
            parseRfc822Date('Tue, 24 Nov 26 10:30:00 GMT'),
            DateTime.utc(2026, 11, 24, 10, 30),
          );
        },
      );

      test(
        'falls back to ISO 8601',
        () {
          expect(
            parseRfc822Date('2026-11-24T10:30:00Z'),
            DateTime.utc(2026, 11, 24, 10, 30),
          );
          expect(parseRfc822Date('yesterday'), isNull);
        },
      );
    },
  );

  group(
    'RssFeedClient',
    () {
      test(
        'fetches and parses, with the validators to send next',
        () async {
          late http.BaseRequest asked;
          final client = RssFeedClient(
            httpClient: MockClient(
              (request) async {
                asked = request;
                return http.Response.bytes(
                  _feed.codeUnits,
                  200,
                  headers: {'etag': '"v1"', 'last-modified': 'Thu, 26 Nov 2026'},
                );
              },
            ),
          );
          final result = valueOf(await client.fetchFeed(_feedUrl));
          expect(
            asked.headers.containsKey('If-None-Match'),
            isFalse,
          );
          final fetched = result as FeedFetched;
          expect(fetched.feed.episodes, hasLength(2));
          expect(fetched.etag, '"v1"');
          expect(fetched.lastModified, 'Thu, 26 Nov 2026');
        },
      );

      test(
        'refuses a body larger than the server said',
        () async {
          final client = RssFeedClient(
            httpClient: MockClient.streaming(
              (request, _) async => http.StreamedResponse(
                Stream.value(_feed.codeUnits),
                200,
                contentLength: 100,
              ),
            ),
          );
          expect(
            failureOf(await client.fetchFeed(_feedUrl)),
            isA<AnswerNotRead>().having(
              (failure) => failure.cause.message,
              'cause',
              const AnswerTooLarge(100).message,
            ),
          );
        },
      );

      test(
        'asks "changed since?" and understands 304',
        () async {
          late http.BaseRequest asked;
          final client = RssFeedClient(
            httpClient: MockClient(
              (request) async {
                asked = request;
                return http.Response('', 304);
              },
            ),
          );
          final result = await client.fetchFeed(
            _feedUrl,
            etag: ETag('"v1"'),
            lastModified: LastModified('Thu, 26 Nov 2026'),
          );
          expect(valueOf(result), isA<FeedNotModified>());
          expect(asked.headers['If-None-Match'], '"v1"');
          expect(
            asked.headers['If-Modified-Since'],
            'Thu, 26 Nov 2026',
          );
        },
      );

      test(
        'reports HTTP errors',
        () async {
          final client = RssFeedClient(
            httpClient: MockClient(
              (_) async => http.Response('', 404),
            ),
          );
          expect(
            failureOf(await client.fetchFeed(_feedUrl)),
            isStatus(404),
          );
        },
      );

      test(
        'an HTTP error keeps its status code, and is not a 304',
        () async {
          final client = RssFeedClient(
            httpClient: MockClient(
              (_) async => http.Response('<rss/>', 500),
            ),
          );
          expect(
            failureOf(await client.fetchFeed(_feedUrl, etag: ETag('"v1"'))),
            isStatus(500),
          );
        },
      );
    },
  );
}
