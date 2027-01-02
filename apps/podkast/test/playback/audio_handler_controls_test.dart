/// The player with a speaker in its place: the position and the volume keys.
library;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/playback.dart';

import '../support/handler_fixture.dart';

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

  test(
    'during a cast, leaving the app keeps the position of the speaker',
    () async {
      final item = PodcastEpisode(podcast, anEpisode('a'));
      await f.handler.playEpisode(item);
      await f.handler.seek(const Duration(minutes: 5));
      await f.handler.pause();

      f.handler.routeTo(_Speaker(0.5));
      await f.history.record(
        item,
        position: const Duration(minutes: 30),
      );
      // The app goes to the background.
      await f.handler.saveProgress();
      expect(
        f.history.progressOf(item)?.position,
        const Duration(minutes: 30),
      );

      // Back on the phone, its player has the position again.
      f.handler.routeTo(null);
      await f.handler.seek(const Duration(minutes: 31));
      expect(
        f.history.progressOf(item)?.position,
        around(const Duration(minutes: 31)),
      );
    },
  );

  group(
    'volume',
    () {
      test(
        'routed to a speaker: the system panel and keys drive it',
        () async {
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
            (f.handler.androidPlaybackInfo.value as RemoteAndroidPlaybackInfo).volume,
            11,
          );
          await f.handler.androidSetRemoteVolume(4);
          expect(speaker.volume, closeTo(0.2, 0.001));

          f.handler.routeTo(null);
          expect(
            f.handler.androidPlaybackInfo.value,
            LocalAndroidPlaybackInfo(),
          );
          await f.handler.androidAdjustRemoteVolume(AndroidVolumeDirection.raise);
          expect(speaker.volume, closeTo(0.2, 0.001));
        },
      );
    },
  );
}
