import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/cast/cast_sync.dart';
import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/sleep_timer.dart';
import 'package:shared_result/testing.dart';

import '../support/fakes.dart';

void main() {
  const kitchen = CastTarget(id: SpeakerId('k'), name: 'Kitchen');
  late FakeCaster caster;
  late FakePlayback playback;
  late CastSync sync;

  PodcastEpisode item(Episode episode) {
    return PodcastEpisode(dartPodcast, episode);
  }

  setUp(() {
    caster = FakeCaster();
    playback = FakePlayback();
    sync = CastSync(
      caster: caster,
      playback: playback,
      sleepTimer: SleepTimer(),
    )..start();
  });
  tearDown(() => sync.dispose());

  Duration? savedAt(Episode episode) {
    return playback.history.progressOf(PodcastEpisode(dartPodcast, episode))?.position;
  }

  test(
    'saves progress as the speaker plays, and on pause',
    () async {
      playback.nowPlaying.value = item(nullSafetyEpisode);
      valueOf(
        await caster.cast(
          kitchen,
          item(nullSafetyEpisode),
          const Duration(minutes: 1),
        ),
      );
      await caster.play();
      await pumpEventQueue();
      expect(
        savedAt(nullSafetyEpisode),
        const Duration(minutes: 1),
      );

      // Less than 5 s on: not yet.
      caster.advanceTo(const Duration(minutes: 1, seconds: 3));
      await pumpEventQueue();
      expect(
        savedAt(nullSafetyEpisode),
        const Duration(minutes: 1),
      );
      caster.advanceTo(const Duration(minutes: 1, seconds: 6));
      await pumpEventQueue();
      expect(
        savedAt(nullSafetyEpisode),
        const Duration(minutes: 1, seconds: 6),
      );

      // Paused on the speaker: saved where it stopped.
      caster.advanceTo(
        const Duration(minutes: 1, seconds: 8),
        playing: false,
      );
      await pumpEventQueue();
      expect(
        savedAt(nullSafetyEpisode),
        const Duration(minutes: 1, seconds: 8),
      );
    },
  );

  test(
    'the phone moves while the speaker connects: it goes there',
    () async {
      final connection = Completer<void>();
      caster.loading = connection;
      playback
        ..nowPlaying.value = item(nullSafetyEpisode)
        ..position.value = const Duration(minutes: 1);
      final cast = caster.cast(
        kitchen,
        item(nullSafetyEpisode),
        const Duration(minutes: 1),
      );
      await playback.seek(const Duration(minutes: 5));
      connection.complete();
      valueOf(await cast);
      await pumpEventQueue();

      expect(
        caster.calls,
        ['cast Kitchen 60', 'seekTo 300'],
      );
      expect(
        savedAt(nullSafetyEpisode),
        const Duration(minutes: 5),
      );
    },
  );

  test(
    'the phone stays while the speaker connects: no seek',
    () async {
      final connection = Completer<void>();
      caster.loading = connection;
      playback
        ..nowPlaying.value = item(nullSafetyEpisode)
        ..position.value = const Duration(minutes: 1);
      final cast = caster.cast(
        kitchen,
        item(nullSafetyEpisode),
        const Duration(minutes: 1),
      );
      // The last position of the phone, late after its pause.
      playback.position.value += const Duration(milliseconds: 200);
      connection.complete();
      valueOf(await cast);
      await pumpEventQueue();

      expect(caster.calls, ['cast Kitchen 60']);
    },
  );

  test(
    'while casting, the volume keys go to the speaker',
    () async {
      expect(playback.remotePlayer, isNull);
      valueOf(
        await caster.cast(
          kitchen,
          item(nullSafetyEpisode),
          Duration.zero,
        ),
      );
      expect(playback.remotePlayer, same(sync));
      await caster.stopCasting();
      expect(playback.remotePlayer, isNull);
    },
  );

  test(
    'an episode ending on the speaker: played, the next one plays '
    'there from where it was',
    () async {
      await playback.history.record(
        PodcastEpisode(dartPodcast, olderEpisode),
        position: const Duration(minutes: 7),
      );
      playback
        ..nowPlaying.value = item(nullSafetyEpisode)
        ..upNext.value = [item(olderEpisode)];
      valueOf(
        await caster.cast(
          kitchen,
          item(nullSafetyEpisode),
          Duration.zero,
        ),
      );

      caster.finish();
      await pumpEventQueue();

      expect(
        playback.history
            .progressOf(
              PodcastEpisode(
                dartPodcast,
                nullSafetyEpisode,
              ),
            )
            ?.isFinished,
        isTrue,
      );
      expect(
        playback.nowPlaying.value,
        item(olderEpisode),
      );
      expect(
        caster.calls.sublist(1),
        ['cast Kitchen 420', 'play'],
      );
      expect(caster.item, item(olderEpisode));
    },
  );

  test(
    'nothing queued: casting ends',
    () async {
      playback.nowPlaying.value = item(nullSafetyEpisode);
      valueOf(
        await caster.cast(
          kitchen,
          item(nullSafetyEpisode),
          Duration.zero,
        ),
      );

      caster.finish();
      await pumpEventQueue();

      expect(playback.nowPlaying.value, isNull);
      expect(caster.calls.last, 'stopCasting');
      expect(caster.isCasting, isFalse);
    },
  );

  test(
    'a file on the phone next: casting ends, it waits on the phone',
    () async {
      final local = PodcastEpisode(
        localShow.podcast,
        localShow.episodes.single,
      );
      playback
        ..nowPlaying.value = item(nullSafetyEpisode)
        ..upNext.value = [local];
      valueOf(
        await caster.cast(
          kitchen,
          item(nullSafetyEpisode),
          Duration.zero,
        ),
      );

      caster.finish();
      await pumpEventQueue();

      expect(playback.nowPlaying.value, local);
      expect(caster.calls.last, 'stopCasting');
    },
  );
}
