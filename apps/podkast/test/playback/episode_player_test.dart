import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/episode_player.dart';
import 'package:podkast/src/playback/playback.dart';
import 'package:podkast/src/playback/sleep_timer.dart';
import 'package:shared_result/testing.dart';

import '../support/fakes.dart';

void main() {
  const kitchen = CastTarget(id: SpeakerId('k'), name: 'Kitchen');
  final item = PodcastEpisode(dartPodcast, nullSafetyEpisode);

  late FakeCaster caster;
  late FakePlayback playback;
  late EpisodePlayer player;

  Future<void> castAt(Duration position) async {
    valueOf(await caster.cast(kitchen, item, position));
    await caster.play();
    caster.calls.clear();
  }

  setUp(() {
    caster = FakeCaster();
    addTearDown(caster.dispose);
    playback = FakePlayback()
      ..position.value = const Duration(minutes: 5)
      ..status.value = const PlaybackStatus(
        bufferedPosition: Duration(minutes: 8),
        duration: Duration(minutes: 10),
        phase: PlayerPhase.ready,
        playing: true,
      );
    player = EpisodePlayer(
      caster: caster,
      playback: playback,
      sleepTimer: SleepTimer(),
    );
  });

  test(
    'on the phone: its state, and its commands',
    () async {
      expect(
        player.state,
        const PlayState(
          buffered: Duration(minutes: 8),
          duration: Duration(minutes: 10),
          isLoading: false,
          isPlaying: true,
          position: Duration(minutes: 5),
        ),
      );
      expect(player.state.playedFraction, 0.5);

      await player.toggle();
      await player.toggle();
      await player.pause();
      await player.seek(const Duration(seconds: 90));
      await player.seekBy(const Duration(seconds: 10));
      expect(
        playback.calls,
        ['pause', 'play', 'pause', 'seek 90', 'seekBy 10'],
      );
      expect(caster.calls, isEmpty);
    },
  );

  test(
    'on the speaker: its state, and its commands',
    () async {
      await castAt(const Duration(minutes: 21));
      expect(
        player.state,
        const PlayState(
          buffered: null,
          duration: Duration(minutes: 42),
          isLoading: false,
          isPlaying: true,
          position: Duration(minutes: 21),
        ),
      );
      expect(player.state.playedFraction, 0.5);

      await player.toggle();
      await player.toggle();
      await player.pause();
      await player.seek(const Duration(seconds: 90));
      await player.seekBy(const Duration(seconds: 10));
      expect(
        caster.calls,
        ['pause', 'play', 'pause', 'seekTo 90', 'seekTo 100'],
      );
      expect(playback.calls, isEmpty);
    },
  );

  test(
    'the phone loads: play and pause do nothing',
    () async {
      playback.status.value = const PlaybackStatus(phase: PlayerPhase.loading);
      expect(player.state.isLoading, isTrue);
      await player.toggle();
      expect(playback.calls, isEmpty);
    },
  );

  test(
    'the speaker connects: play and pause do nothing',
    () async {
      final connection = Completer<void>();
      caster.loading = connection;
      final cast = caster.cast(kitchen, item, Duration.zero);
      caster.calls.clear();
      expect(player.state.isLoading, isTrue);
      await player.toggle();
      expect(caster.calls, isEmpty);
      expect(playback.calls, isEmpty);

      connection.complete();
      valueOf(await cast);
      await player.toggle();
      expect(caster.calls, ['play']);
    },
  );

  test(
    'no length: no played share',
    () {
      playback.status.value = const PlaybackStatus();
      expect(player.state.playedFraction, 0);
    },
  );

  test(
    'a change of the phone or of the speaker notifies',
    () async {
      var changes = 0;
      void count() {
        changes++;
      }

      final source = player.changes..addListener(count);
      addTearDown(() => source.removeListener(count));

      playback.position.value = const Duration(minutes: 6);
      expect(changes, 1);
      playback.status.value = const PlaybackStatus();
      expect(changes, 2);
      await castAt(Duration.zero);
      expect(changes, 4);
    },
  );
}
