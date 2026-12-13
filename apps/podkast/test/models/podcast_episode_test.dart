import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';

void main() {
  Podcast show(String feedUrl) =>
      Podcast(feedUrl: Uri.parse(feedUrl), title: 'A show');
  Episode episode({String? imageUrl}) => Episode(
    audioUrl: Uri.parse('https://example.com/1.mp3'),
    guid: 'ep-1',
    imageUrl: imageUrl == null ? null : Uri.parse(imageUrl),
    title: 'Episode 1',
  );

  test('the key is the feed and the guid, and gives them back', () {
    final key = PodcastEpisode(show('https://example.com/feed'), episode()).key;
    expect(key, 'https://example.com/feed#ep-1');
    expect(key, const EpisodeKey.stored('https://example.com/feed#ep-1'));
    expect(key.feedUrl, 'https://example.com/feed');
    expect(key.guid, 'ep-1');
  });

  test('a "#" in the guid does not change the split', () {
    final key = EpisodeKey(Uri.directory('/music/Show #1'), '/music/a#b.mp3');
    expect(key.feedUrl, 'file:///music/Show%20%231/');
    expect(key.guid, '/music/a#b.mp3');
  });

  test('the same guid in two feeds: two episodes', () {
    final one = PodcastEpisode(show('https://example.com/one'), episode());
    final two = PodcastEpisode(show('https://example.com/two'), episode());
    expect(one, isNot(two));
    expect(one, PodcastEpisode(show('https://example.com/one'), episode()));
  });

  test('its artwork, or the one of the podcast', () {
    final podcast = Podcast(
      artworkUrl: Uri.parse('https://example.com/show.jpg'),
      feedUrl: Uri.parse('https://example.com/feed'),
      title: 'A show',
    );
    const own = 'https://example.com/1.jpg';
    expect(PodcastEpisode(podcast, episode()).artworkUrl, podcast.artworkUrl);
    expect(
      PodcastEpisode(podcast, episode(imageUrl: own)).artworkUrl,
      Uri.parse(own),
    );
  });
}
