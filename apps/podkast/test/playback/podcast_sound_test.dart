import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/podcast_sound.dart';
import 'package:shared_storage/settings.dart';

import '../support/handler_fixture.dart';

final _other = Podcast(
  feedUrl: FeedUrl(
    Uri.parse(
      'https://example.com/quiet.xml',
    ),
  ),
  title: 'Quiet Show',
);

void main() {
  group(
    'PodcastSoundStore',
    () {
      test(
        'kept across runs, by podcast; defaults not stored',
        () async {
          final settings = MemorySettings();
          final sounds = PodcastSoundStore(settings);
          await sounds.setSpeed(podcast.feedUrl, PlaybackSpeed(1.5));
          await sounds.setBoost(_other.feedUrl, BoostLevel.medium);

          final reloaded = PodcastSoundStore(settings);
          await reloaded.load();
          expect(
            reloaded.of(podcast.feedUrl),
            PodcastSound(speed: PlaybackSpeed(1.5)),
          );
          expect(
            reloaded.of(_other.feedUrl),
            const PodcastSound(boost: BoostLevel.medium),
          );

          await reloaded.setBoost(_other.feedUrl, BoostLevel.off);
          expect(
            settings.values.values.single,
            isNot(contains('quiet')),
          );
        },
      );

      test(
        'unreadable: starts afresh',
        () async {
          for (final saved in ['{', '{"${podcast.feedUrl}":null}']) {
            final settings = MemorySettings()..values[const SettingKey('playback.perPodcast')] = saved;
            final sounds = PodcastSoundStore(settings);
            await sounds.load();
            expect(
              sounds.of(podcast.feedUrl),
              const PodcastSound(),
            );
          }
        },
      );
    },
  );

  test(
    'a stored speed or boost out of the limits: the default',
    () {
      for (final speed in [0, -1, null]) {
        final json = {'boostDb': 7, 'speed': speed};
        expect(
          PodcastSound.fromJson(json),
          const PodcastSound(),
        );
      }
      expect(
        PodcastSound.fromJson(const {'boostDb': 15, 'speed': 2}),
        PodcastSound(
          boost: BoostLevel.strong,
          speed: PlaybackSpeed(2),
        ),
      );
    },
  );

  test(
    'a speed is more than 0',
    () {
      for (final speed in [0.0, -1.0, double.nan, double.infinity]) {
        expect(
          () => PlaybackSpeed(speed),
          throwsArgumentError,
        );
      }
    },
  );

  group(
    'the player',
    () {
      final f = HandlerFixture.setUp();

      test(
        'plays each podcast at its own speed and boost',
        () async {
          await f.sounds.setSpeed(podcast.feedUrl, PlaybackSpeed(1.5));
          await f.sounds.setBoost(_other.feedUrl, BoostLevel.medium);

          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          expect(f.handler.status.value.speed, 1.5);
          expect(f.boost.gains.last, BoostLevel.off);

          await f.handler.playEpisode(PodcastEpisode(_other, anEpisode('b')));
          await pumpEventQueue();
          expect(f.handler.status.value.speed, 1.0);
          expect(f.boost.gains.last, BoostLevel.medium);
        },
      );

      test(
        'the system changes the speed too, never to 0',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await f.handler.setSpeed(1.5);
          await f.handler.setSpeed(0);
          expect(f.sounds.of(podcast.feedUrl).speed, 1.5);
        },
      );

      test(
        'changing them while playing keeps them for that podcast',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await f.handler.changeSpeed(PlaybackSpeed(1.25));
          await f.handler.setBoost(BoostLevel.light);

          expect(
            f.sounds.of(podcast.feedUrl),
            PodcastSound(
              boost: BoostLevel.light,
              speed: PlaybackSpeed(1.25),
            ),
          );
          expect(f.boost.gains.last, BoostLevel.light);
          expect(
            f.sounds.of(_other.feedUrl),
            const PodcastSound(),
          );
        },
      );
    },
  );
}
