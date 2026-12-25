/// The player's sleep timer, and where the volume keys go.
library;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/playback.dart';

import 'handler_fixture.dart';

/// A speaker: only its volume, applied at once.
class _Speaker extends ChangeNotifier implements RemotePlayer {
  _Speaker(this.volume);

  @override
  double? volume;

  @override
  Future<void> playEpisode(PodcastEpisode item) async {}

  @override
  Future<void> replaceWith(PodcastEpisode? next) async {}

  @override
  Future<void> setVolume(double volume) async {
    this.volume = volume;
    notifyListeners();
  }
}

void main() {
  final f = HandlerFixture.setUp();

  group('sleep timer', () {
    test(
      'pauses after the set listening time, counting only while playing',
      () async {
        await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
        f.handler.setSleepTimer(const Duration(minutes: 5));

        f.handler.sleepTick(const Duration(minutes: 3));
        expect(
          f.handler.sleepTimer.value?.remaining,
          const Duration(minutes: 2),
        );

        await f.handler.pause();
        f.handler.sleepTick(const Duration(minutes: 10)); // Paused: no change.
        expect(
          f.handler.sleepTimer.value?.remaining,
          const Duration(minutes: 2),
        );

        await f.handler.play();
        await pumpEventQueue();
        f.handler.sleepTick(const Duration(minutes: 2));
        await pumpEventQueue();
        expect(f.handler.sleepTimer.value, isNull);
        expect(f.handler.status.value.playing, isFalse);
      },
    );

    test(
      'end of episode = remaining listening time, synced on seeks',
      () async {
        await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
        await f.handler.seek(const Duration(minutes: 20)); // 30 min episode.

        f.handler.setSleepTimerToEndOfEpisode();
        expect(f.handler.sleepTimer.value?.endOfEpisode, isTrue);
        expect(
          f.handler.sleepTimer.value?.remaining,
          around(const Duration(minutes: 10)),
        );

        await f.handler.setSpeed(2);
        await f.handler.seek(const Duration(minutes: 26));
        f.handler.sleepTick(const Duration(seconds: 1));
        // 4 minutes left at 2x = 2 minutes of listening.
        expect(
          f.handler.sleepTimer.value?.remaining,
          around(const Duration(minutes: 2)),
        );
      },
    );

    test('end of episode pauses instead of chaining the queue', () async {
      await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
      await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode('b')));
      f.handler.setSleepTimerToEndOfEpisode();

      f.platform.player.complete();
      await pumpEventQueue();

      expect(f.handler.sleepTimer.value, isNull);
      expect(f.handler.status.value.playing, isFalse);
      expect(f.platform.player.loads, hasLength(1));
      expect(f.handler.upNext.value.map((i) => i.episode.guid), ['b']);
    });

    test('cancel', () async {
      f.handler.setSleepTimer(const Duration(minutes: 15));
      f.handler.cancelSleepTimer();
      expect(f.handler.sleepTimer.value, isNull);
    });
  });

  test(
    'during a cast, leaving the app keeps the position of the speaker',
    () async {
      final item = PodcastEpisode(podcast, anEpisode('a'));
      await f.handler.playEpisode(item);
      await f.handler.seek(const Duration(minutes: 5));
      await f.handler.pause();

      f.handler.routeTo(_Speaker(0.5));
      await f.history.record(item, position: const Duration(minutes: 30));
      // The app goes to the background.
      await f.handler.saveProgress();
      expect(f.history.progressOf(item)?.position, const Duration(minutes: 30));

      // Back on the phone, its player has the position again.
      f.handler.routeTo(null);
      await f.handler.seek(const Duration(minutes: 31));
      expect(
        f.history.progressOf(item)?.position,
        around(const Duration(minutes: 31)),
      );
    },
  );

  group('volume', () {
    test('routed to a speaker: the system panel and keys drive it', () async {
      final speaker = _Speaker(0.5);
      f.handler.routeTo(speaker);
      expect(
        f.handler.androidPlaybackInfo.value,
        RemoteAndroidPlaybackInfo(
          maxVolume: 20,
          volume: 10,
          volumeControlType: AndroidVolumeControlType.absolute,
        ),
      );

      await f.handler.androidAdjustRemoteVolume(AndroidVolumeDirection.raise);
      expect(speaker.volume, closeTo(0.55, 0.001));
      expect(
        (f.handler.androidPlaybackInfo.value as RemoteAndroidPlaybackInfo)
            .volume,
        11,
      );
      await f.handler.androidSetRemoteVolume(4);
      expect(speaker.volume, closeTo(0.2, 0.001));

      f.handler.routeTo(null);
      expect(f.handler.androidPlaybackInfo.value, LocalAndroidPlaybackInfo());
      await f.handler.androidAdjustRemoteVolume(AndroidVolumeDirection.raise);
      expect(speaker.volume, closeTo(0.2, 0.001));
    });
  });
}
