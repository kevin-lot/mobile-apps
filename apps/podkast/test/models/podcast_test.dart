import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/podcast.dart';

void main() {
  group(
    'fromPodcastIndex',
    () {
      test(
        'keeps positive counts and ids, and the link',
        () {
          final podcast = Podcast.fromPodcastIndex({
            'artwork': 'https://x/art.png',
            'episodeCount': 3,
            'itunesId': 42,
            'link': ' https://x/site ',
            'title': 'T',
            'url': 'https://x/f.xml',
          });
          expect(
            podcast?.artworkUrl,
            Uri.parse('https://x/art.png'),
          );
          expect(podcast?.episodeCount, 3);
          expect(podcast?.itunesId, 42);
          expect(
            podcast?.link,
            Uri.parse('https://x/site'),
          );
        },
      );

      test(
        'drops zero, negative or other counts and ids, and empty texts',
        () {
          for (final (count, id) in [(0, 0), (-1, -5), ('3', '42')]) {
            final podcast = Podcast.fromPodcastIndex({
              'artwork': ' ',
              'episodeCount': count,
              'image': '',
              'itunesId': id,
              'link': '',
              'url': 'https://x/f.xml',
            });
            expect(podcast?.artworkUrl, isNull);
            expect(
              podcast?.episodeCount,
              isNull,
              reason: '$count',
            );
            expect(podcast?.itunesId, isNull, reason: '$id');
            expect(podcast?.link, isNull);
            expect(podcast?.title, 'Untitled podcast');
          }
        },
      );

      test(
        'one bad address or date leaves the rest',
        () {
          const bad = 'http://[bad';
          final podcast = Podcast.fromPodcastIndex({
            'artwork': bad,
            'link': bad,
            'newestItemPubdate': 9000000000000000,
            'title': 'T',
            'url': 'https://x/f.xml',
          });
          expect(podcast?.title, 'T');
          expect(podcast?.artworkUrl, isNull);
          expect(podcast?.lastEpisodeAt, isNull);
          expect(podcast?.link, isNull);
          expect(
            Podcast.fromPodcastIndex({'url': bad}),
            isNull,
          );
        },
      );
    },
  );

  group(
    'fromItunes',
    () {
      Map<String, dynamic> result({
        required Object? count,
        required Object? idValue,
      }) {
        return {
          'collectionId': idValue,
          'feedUrl': 'https://x/f.xml',
          'trackCount': count,
        };
      }

      test(
        'keeps positive counts and ids, and the small artwork',
        () {
          final podcast = Podcast.fromItunes({
            ...result(count: 3, idValue: 42),
            'artworkUrl100': 'https://x/100.jpg',
            'artworkUrl600': '',
          });
          expect(
            podcast?.artworkUrl,
            Uri.parse('https://x/100.jpg'),
          );
          expect(podcast?.episodeCount, 3);
          expect(podcast?.itunesId, 42);
        },
      );

      test(
        'drops zero, negative or other counts and ids',
        () {
          for (final (count, id) in [(0, 0), (-1, -5), ('3', '42')]) {
            final podcast = Podcast.fromItunes(result(count: count, idValue: id));
            expect(podcast, isNotNull);
            expect(podcast?.artworkUrl, isNull);
            expect(
              podcast?.episodeCount,
              isNull,
              reason: '$count',
            );
            expect(podcast?.itunesId, isNull, reason: '$id');
          }
        },
      );
    },
  );
}
