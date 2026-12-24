import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/media_item.dart';
import 'package:podkast/src/playback/playback.dart';
import 'package:podkast/src/ui/formatting.dart';

final _podcast = Podcast(
  artworkUrl: ArtworkUrl(Uri.parse('https://example.com/show.jpg')),
  author: 'Jane Doe',
  feedUrl: FeedUrl(Uri.parse('https://example.com/feed.xml')),
  title: 'Example Show',
);

void main() {
  test('mediaItemFor maps episode and show for system controls', () {
    final item = mediaItemFor(PodcastEpisode(_podcast, _episode()));

    expect(item.id, 'https://example.com/ep1.mp3');
    expect(item.title, 'Episode 1');
    expect(item.album, 'Example Show');
    expect(item.artist, 'Jane Doe');
    expect(item.duration, const Duration(minutes: 30));
    expect(item.artUri, Uri.parse('https://example.com/show.jpg'));
    expect(item.extras, {'guid': 'ep-1'});
  });

  test('an image of the podcasts folder: no address for the system', () {
    final item = mediaItemFor(
      PodcastEpisode(
        _podcast,
        _episode(imageUrl: ArtworkUrl(Uri.parse('content://folder/cover.jpg'))),
      ),
    );
    expect(item.artUri, isNull);
    expect(withArtworkFile(item, File('/copies/a.image')).extras, {
      'artCacheFile': '/copies/a.image',
      'guid': 'ep-1',
    });
  });

  test('episode artwork wins over show artwork', () {
    final nowPlaying = PodcastEpisode(
      _podcast,
      _episode(imageUrl: ArtworkUrl(Uri.parse('https://example.com/ep.jpg'))),
    );
    expect(nowPlaying.artworkUrl, Uri.parse('https://example.com/ep.jpg'));
  });

  test('PlaybackStatus.copyWith keeps or clears the error', () {
    const failed = PlaybackStatus(error: 'boom');
    expect(failed.copyWith(playing: true).error, 'boom');
    expect(failed.copyWith(clearError: true).error, isNull);
  });

  test('formatBytes', () {
    expect(formatBytes(ByteSize(512)), '512 B');
    expect(formatBytes(ByteSize(2048)), '2 KB');
    expect(formatBytes(ByteSize(45 * 1024 * 1024)), '45 MB');
    expect(formatBytes(ByteSize(1395864371)), '1.3 GB');
  });

  test('formatPosition uses clock style', () {
    expect(formatPosition(Duration.zero), '0:00');
    expect(formatPosition(const Duration(minutes: 2, seconds: 3)), '2:03');
    expect(
      formatPosition(const Duration(hours: 1, minutes: 2, seconds: 3)),
      '1:02:03',
    );
  });
}

Episode _episode({ArtworkUrl? imageUrl}) => Episode(
  audioUrl: AudioUrl(Uri.parse('https://example.com/ep1.mp3')),
  duration: const Duration(minutes: 30),
  guid: EpisodeId('ep-1'),
  imageUrl: imageUrl,
  title: 'Episode 1',
);
