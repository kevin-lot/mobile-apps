/// The sleep timer: its time with fake players, then its moves with the real
/// player of the phone. On a speaker: `cast_playback_test.dart`.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/episode_player.dart';
import 'package:podkast/src/playback/playback.dart';
import 'package:podkast/src/playback/podcast_sound.dart';
import 'package:podkast/src/playback/sleep_timer.dart';

import '../support/fake_playback.dart';
import 'handler_fixture.dart';

void main() {
  /// Plays an episode of 30 minutes from its start.
  FakePlayback playing() => FakePlayback()
    ..status.value = const PlaybackStatus(
      duration: Duration(minutes: 30),
      phase: PlayerPhase.ready,
      playing: true,
    );

  /// On the clock of [tester]: `pump` moves the time.
  SleepTimer timerOf(WidgetTester tester, Playback playback) {
    final timer = SleepTimer(clock: tester.binding.clock.now);
    timer.follow(
      EpisodePlayer(caster: NoCaster(), playback: playback, sleepTimer: timer),
    );
    addTearDown(timer.dispose);
    return timer;
  }

  group('its time', () {
    testWidgets('pauses at its time, once', (tester) async {
      final playback = playing();
      final timer = timerOf(tester, playback)
        ..start(const Duration(minutes: 10));
      await tester.pump(const Duration(minutes: 9, seconds: 59));
      expect(playback.calls, isEmpty);
      expect(timer.timeLeft, const Duration(seconds: 1));

      await tester.pump(const Duration(seconds: 1));
      expect(playback.calls, ['pause']);
      expect(timer.value, isNull);

      // The user plays again: no limit.
      await playback.play();
      await tester.pump(const Duration(hours: 1));
      expect(playback.calls, ['pause', 'play']);
    });

    testWidgets('a pause and a load do not count', (tester) async {
      final playback = playing();
      final timer = timerOf(tester, playback)
        ..start(const Duration(minutes: 10));
      await tester.pump(const Duration(minutes: 3));
      await playback.pause();
      await tester.pump(const Duration(hours: 1));
      expect(timer.timeLeft, const Duration(minutes: 7));

      await playback.play();
      final ready = playback.status.value;
      playback.status.value = ready.copyWith(phase: PlayerPhase.loading);
      await tester.pump(const Duration(minutes: 1));
      expect(timer.timeLeft, const Duration(minutes: 7));

      playback
        ..calls.clear()
        ..status.value = ready;
      await tester.pump(const Duration(minutes: 6, seconds: 59));
      expect(playback.calls, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      expect(playback.calls, ['pause']);
    });

    testWidgets('started in pause: it waits for the play', (tester) async {
      final playback = playing();
      await playback.pause();
      final timer = timerOf(tester, playback)
        ..start(const Duration(minutes: 5));
      await tester.pump(const Duration(minutes: 5));
      expect(timer.timeLeft, const Duration(minutes: 5));
    });

    testWidgets('a new choice replaces the one before', (tester) async {
      final playback = playing();
      timerOf(tester, playback)
        ..start(const Duration(minutes: 5))
        ..start(const Duration(minutes: 15));
      await tester.pump(const Duration(minutes: 14));
      expect(playback.calls, isEmpty);
      await tester.pump(const Duration(minutes: 1));
      expect(playback.calls, ['pause']);
    });

    testWidgets('turned off: no pause', (tester) async {
      final playback = playing();
      timerOf(tester, playback)
        ..start(const Duration(minutes: 5))
        ..cancel();
      await tester.pump(const Duration(minutes: 5));
      expect(playback.calls, isEmpty);
    });

    testWidgets('end of episode: pauses at the end', (tester) async {
      final playback = playing()..position.value = const Duration(minutes: 28);
      timerOf(tester, playback).startEndOfEpisode();
      await tester.pump(const Duration(minutes: 2));
      expect(playback.calls, ['pause']);
    });

    testWidgets('end of episode: nothing without a length', (tester) async {
      final playback = FakePlayback()
        ..status.value = const PlaybackStatus(playing: true);
      final timer = timerOf(tester, playback)..startEndOfEpisode();
      expect(timer.value, isNull);
    });
  });

  group('with the player of the phone', () {
    final f = HandlerFixture.setUp();
    final first = PodcastEpisode(podcast, anEpisode('a'));
    final next = PodcastEpisode(podcast, anEpisode('b'));

    /// [first] plays, 30 minutes, and [next] waits in the queue.
    setUp(() async {
      await f.handler.playEpisode(first);
      await f.handler.addToQueue(next);
      await pumpEventQueue();
    });

    test('end of episode: a seek and a change of speed move it', () async {
      f.sleepTimer.startEndOfEpisode();
      await f.handler.seek(const Duration(minutes: 20));
      expect(f.sleepTimer.timeLeft, const Duration(minutes: 10));

      await pumpEventQueue();
      await f.handler.changeSpeed(PlaybackSpeed(2));
      expect(f.sleepTimer.timeLeft, around(const Duration(minutes: 5)));

      await f.handler.fastForward();
      expect(
        f.sleepTimer.timeLeft,
        around(const Duration(minutes: 4, seconds: 55)),
      );
    });

    test('end of episode: a seek past the end moves nothing', () async {
      await f.handler.seek(const Duration(minutes: 29, seconds: 55));
      await pumpEventQueue();
      f.sleepTimer.startEndOfEpisode();
      await f.handler.fastForward();
      expect(f.sleepTimer.timeLeft, around(const Duration(seconds: 5)));
    });

    test('set to a time: a seek and a change of speed move nothing', () async {
      f.sleepTimer.start(const Duration(minutes: 5));
      await f.handler.seek(const Duration(minutes: 20));
      await f.handler.changeSpeed(PlaybackSpeed(2));
      expect(f.sleepTimer.timeLeft, const Duration(minutes: 5));
    });

    test('the time goes on in the next episode', () async {
      f.sleepTimer.start(const Duration(minutes: 5));
      f.now = f.now.add(const Duration(minutes: 3));
      f.platform.player.complete();
      await pumpEventQueue();
      expect(f.handler.nowPlaying.value, next);
      expect(f.handler.status.value.playing, isTrue);
      expect(f.sleepTimer.timeLeft, const Duration(minutes: 2));
    });

    test('the phone slept past the time: the next one is in pause', () async {
      f.sleepTimer.start(const Duration(minutes: 5));
      f.now = f.now.add(const Duration(minutes: 20));
      final load = f.platform.player.loadGate = Completer<void>();
      f.platform.player.complete();
      await pumpEventQueue();
      load.complete();
      await pumpEventQueue();
      expect(f.handler.nowPlaying.value, next);
      expect(f.handler.status.value.playing, isFalse);
      expect(f.sleepTimer.value, isNull);
    });

    test('the last episode ends: the timer is off', () async {
      await f.handler.clearQueue();
      f.sleepTimer.start(const Duration(minutes: 5));
      f.platform.player.complete();
      await pumpEventQueue();
      expect(f.handler.nowPlaying.value, isNull);
      expect(f.sleepTimer.value, isNull);
    });

    test('a pause during the record of the end stays', () async {
      await f.stopAtEnd();
      expect(f.handler.nowPlaying.value, first);
      expect(f.handler.status.value.playing, isFalse);
      expect(f.handler.upNext.value, [next]);
    });
  });
}
