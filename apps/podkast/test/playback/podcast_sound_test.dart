import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/podcast_sound.dart';
import 'package:shared_storage/settings.dart';

import 'handler_fixture.dart';

final _other = Podcast(
  feedUrl: FeedUrl(Uri.parse('https://example.com/quiet.xml')),
  title: 'Quiet Show',
);

void main() {
  group('PodcastSoundStore', () {
    test('kept across runs, by podcast; defaults not stored', () async {
      final settings = MemorySettings();
      final sounds = PodcastSoundStore(settings);
      await sounds.setSpeed(podcast.feedUrl, 1.5);
      await sounds.setBoost(_other.feedUrl, 10);

      final reloaded = PodcastSoundStore(settings);
      await reloaded.load();
      expect(reloaded.of(podcast.feedUrl), const PodcastSound(speed: 1.5));
      expect(reloaded.of(_other.feedUrl), const PodcastSound(boostDb: 10));

      await reloaded.setBoost(_other.feedUrl, 0);
      expect(settings.values.values.single, isNot(contains('quiet')));
    });

    test('unreadable: starts afresh', () async {
      final settings = MemorySettings()
        ..values[const SettingKey('playback.perPodcast')] = '{';
      final sounds = PodcastSoundStore(settings);
      await sounds.load();
      expect(sounds.of(podcast.feedUrl), const PodcastSound());
    });
  });

  group('the player', () {
    final f = HandlerFixture.setUp();

    test('plays each podcast at its own speed and boost', () async {
      await f.sounds.setSpeed(podcast.feedUrl, 1.5);
      await f.sounds.setBoost(_other.feedUrl, 10);

      await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
      expect(f.handler.status.value.speed, 1.5);
      expect(f.boost.gains.last, 0);

      await f.handler.playEpisode(PodcastEpisode(_other, anEpisode('b')));
      await pumpEventQueue();
      expect(f.handler.status.value.speed, 1.0);
      expect(f.boost.gains.last, 10);
    });

    test('changing them while playing keeps them for that podcast', () async {
      await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
      await f.handler.setSpeed(1.25);
      await f.handler.setBoost(5);

      expect(
        f.sounds.of(podcast.feedUrl),
        const PodcastSound(boostDb: 5, speed: 1.25),
      );
      expect(f.boost.gains.last, 5);
      expect(f.sounds.of(_other.feedUrl), const PodcastSound());
    });
  });
}
