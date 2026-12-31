import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';

void main() {
  Podcast show(String feedUrl) {
    return Podcast(
      feedUrl: FeedUrl(Uri.parse(feedUrl)),
      title: 'A show',
    );
  }

  Episode episode({String? imageUrl}) {
    return Episode(
      audioUrl: AudioUrl(Uri.parse('https://example.com/1.mp3')),
      guid: EpisodeId('ep-1'),
      imageUrl: ArtworkUrl.tryParse(imageUrl),
      title: 'Episode 1',
    );
  }

  test(
    'the key is the feed and the guid, and gives them back',
    () {
      final key = PodcastEpisode(
        show('https://example.com/feed'),
        episode(),
      ).key;
      expect(key, 'https://example.com/feed#ep-1');
      expect(
        key,
        const EpisodeKey.stored('https://example.com/feed#ep-1'),
      );
      expect(key.id, 'ep-1');
      expect(
        key.idIn(show('https://example.com/feed').feedUrl),
        'ep-1',
      );
      expect(
        key.idIn(show('https://example.com/other').feedUrl),
        isNull,
      );
    },
  );

  test(
    'a "#" in the guid does not change the split',
    () {
      final folder = FolderUrl.ofShow(ShowFolder('/music/Show #1'));
      final key = EpisodeKey(folder.feed, EpisodeId('/music/a#b.mp3'));
      expect(key.id, '/music/a#b.mp3');
      expect(key.idIn(folder.feed), '/music/a#b.mp3');
      expect(
        key.isIn(FolderUrl.ofShow(ShowFolder('/music'))),
        isTrue,
      );
      expect(
        key.isIn(FolderUrl.ofShow(ShowFolder('/mus'))),
        isFalse,
      );
    },
  );

  test(
    'the same guid in two feeds: two episodes',
    () {
      final one = PodcastEpisode(
        show('https://example.com/one'),
        episode(),
      );
      final two = PodcastEpisode(
        show('https://example.com/two'),
        episode(),
      );
      expect(one, isNot(two));
      expect(
        one,
        PodcastEpisode(
          show('https://example.com/one'),
          episode(),
        ),
      );
    },
  );

  test(
    'its artwork, or the one of the podcast',
    () {
      final podcast = Podcast(
        artworkUrl: ArtworkUrl(
          Uri.parse(
            'https://example.com/show.jpg',
          ),
        ),
        feedUrl: FeedUrl(Uri.parse('https://example.com/feed')),
        title: 'A show',
      );
      const own = 'https://example.com/1.jpg';
      expect(
        PodcastEpisode(podcast, episode()).artworkUrl,
        podcast.artworkUrl,
      );
      expect(
        PodcastEpisode(podcast, episode(imageUrl: own)).artworkUrl,
        Uri.parse(own),
      );
    },
  );
}
