import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/episode_identity.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';

void main() {
  final date = DateTime.utc(2026, 11, 20, 12);

  group('episodeIdFor', () {
    test('the guid when the feed gives one', () {
      expect(
        episodeIdFor(
          audioUrl: AudioUrl(Uri.parse('https://x/a.mp3')),
          guid: ' abc ',
        ),
        'abc',
      );
    });

    test('without a guid, h1: and the full SHA-1 of audio URL and date', () {
      final id = episodeIdFor(
        audioUrl: AudioUrl(Uri.parse('https://x/a.mp3')),
        guid: null,
        publishedAt: date,
      );
      expect(id, startsWith(computedIdPrefix));
      expect(id.value.length, computedIdPrefix.length + 40);
    });

    test('idempotent, and blind to tracking parameters and case', () {
      EpisodeId id(String url) => episodeIdFor(
        audioUrl: AudioUrl(Uri.parse(url)),
        guid: '',
        publishedAt: date,
      );
      final plain = id('https://cdn.example.com/a.mp3?id=7');
      expect(id('https://cdn.example.com/a.mp3?id=7'), plain);
      expect(
        id('HTTPS://CDN.Example.com/a.mp3?utm_source=rss&id=7&fbclid=z#t=3'),
        plain,
      );
      // Real query parameters and the date tell episodes apart.
      expect(id('https://cdn.example.com/a.mp3?id=8'), isNot(plain));
      expect(
        episodeIdFor(
          audioUrl: AudioUrl(Uri.parse('https://cdn.example.com/a.mp3?id=7')),
          guid: null,
          publishedAt: date.add(const Duration(days: 1)),
        ),
        isNot(plain),
      );
    });
  });

  group('uniqueEpisodes', () {
    test('an episode published twice is kept once', () {
      final unique = uniqueEpisodes([
        _episode('a', 'https://x/a.mp3'),
        _episode('a', 'https://x/a.mp3?utm_medium=feed'),
        _episode('b', 'https://x/b.mp3'),
      ]);
      expect(unique.map((e) => e.guid), ['a', 'b']);
    });

    test('a guid reused for another file gets a suffix', () {
      final unique = uniqueEpisodes([
        _episode('a', 'https://x/a.mp3'),
        _episode('a', 'https://x/other.mp3'),
      ]);
      expect(unique.first.guid, 'a');
      expect(unique.last.guid, startsWith('a#$computedIdPrefix'));
      expect(unique.last.title, 'a');
    });
  });
}

Episode _episode(String guid, String audio) => Episode(
  audioUrl: AudioUrl(Uri.parse(audio)),
  guid: EpisodeId(guid),
  title: guid,
);
