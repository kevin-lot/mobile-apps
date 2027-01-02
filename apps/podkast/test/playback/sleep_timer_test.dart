/// The sleep timer: its hourglass with a fake player, then its stop with the
/// real player of the phone. On a speaker: `cast_playback_test.dart`.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/episode_player.dart';
import 'package:podkast/src/playback/sleep_timer.dart';

import '../support/fake_playback.dart';
import '../support/handler_fixture.dart';

void main() {
  group(
    'its hourglass',
    () {
      late FakePlayback playback;
      late SleepTimer timer;

      setUp(() {
        playback = FakePlayback();
        timer = SleepTimer();
        timer.follow(
          EpisodePlayer(
            caster: NoCaster(),
            playback: playback,
            sleepTimer: timer,
          ),
        );
        addTearDown(timer.dispose);
      });

      testWidgets(
        'goes down each second, then pauses once',
        (tester) async {
          timer.start(const Duration(minutes: 10));
          expect(
            timer.value,
            const SleepCountdown(Duration(minutes: 10)),
          );
          await tester.pump(const Duration(minutes: 9, seconds: 59));
          expect(
            timer.value,
            const SleepCountdown(Duration(seconds: 1)),
          );
          expect(playback.calls, isEmpty);

          await tester.pump(const Duration(seconds: 1));
          expect(playback.calls, ['pause']);
          expect(timer.value, isNull);
          expect(timer.isStopped, isTrue);
          await tester.pump(const Duration(hours: 1));
          expect(playback.calls, ['pause']);
        },
      );

      testWidgets(
        'a new choice replaces the one before',
        (tester) async {
          timer
            ..start(const Duration(minutes: 5))
            ..start(const Duration(minutes: 15));
          await tester.pump(const Duration(minutes: 14));
          expect(playback.calls, isEmpty);
          await tester.pump(const Duration(minutes: 1));
          expect(playback.calls, ['pause']);
        },
      );

      testWidgets(
        'end of episode replaces it too',
        (tester) async {
          timer
            ..start(const Duration(minutes: 5))
            ..startEndOfEpisode();
          await tester.pump(const Duration(minutes: 5));
          expect(playback.calls, isEmpty);
          expect(timer.value, isA<SleepAtEndOfEpisode>());
        },
      );

      testWidgets(
        'turned off: no stop',
        (tester) async {
          timer
            ..start(const Duration(minutes: 5))
            ..cancel();
          await tester.pump(const Duration(minutes: 5));
          expect(playback.calls, isEmpty);
          expect(timer.stopsAtEnd(), isFalse);
        },
      );

      test(
        'seconds that come late count',
        () async {
          timer.start(const Duration(seconds: 3));
          // Dart is blocked, as in a phone that sleeps.
          final blocked = Stopwatch()..start();
          while (blocked.elapsed < const Duration(milliseconds: 2100)) {}
          await Future<void>.delayed(const Duration(milliseconds: 20));
          expect(
            timer.value,
            const SleepCountdown(Duration(seconds: 1)),
          );
        },
      );
    },
  );

  group(
    'with the player of the phone',
    () {
      final f = HandlerFixture.setUp();
      final first = PodcastEpisode(podcast, anEpisode('a'));
      final next = PodcastEpisode(podcast, anEpisode('b'));

      /// [first] plays, and [next] waits in the queue.
      setUp(() async {
        await f.handler.playEpisode(first);
        await f.handler.addToQueue(next);
        await pumpEventQueue();
      });

      Future<void> end() async {
        f.platform.player.complete();
        await pumpEventQueue();
      }

      void expectNextWaits() {
        expect(
          f.history.progressOf(first)?.isFinished,
          isTrue,
        );
        expect(f.handler.nowPlaying.value, next);
        expect(f.handler.upNext.value, isEmpty);
        expect(f.handler.status.value.playing, isFalse);
      }

      test(
        'the time is out: the episode stays, in pause',
        () async {
          await f.runOut();
          expect(f.handler.nowPlaying.value, first);
          expect(f.handler.status.value.playing, isFalse);

          // The user plays: the episodes follow each other again.
          await f.handler.play();
          await end();
          expect(f.handler.nowPlaying.value, next);
          expect(f.handler.status.value.playing, isTrue);
        },
      );

      test(
        'the time is out during a call: no play after the call',
        () async {
          // just_audio pauses, then plays, without the handler.
          await f.player.pause();
          await f.runOut();
          unawaited(f.player.play());
          await pumpEventQueue();
          expect(f.handler.nowPlaying.value, first);
          expect(f.handler.status.value.playing, isFalse);
        },
      );

      test(
        'the pause crosses the end: the next one waits',
        () async {
          await f.runOut();
          await end();
          expectNextWaits();
        },
      );

      test(
        'the time is out during a load: the next one waits',
        () async {
          final load = f.platform.player.loadGate = Completer<void>();
          await end();
          await f.runOut();
          load.complete();
          await pumpEventQueue();
          expectNextWaits();
        },
      );

      test(
        'end of episode: the next one waits, play starts it',
        () async {
          f.sleepTimer.startEndOfEpisode();
          await f.handler.seek(const Duration(minutes: 20));
          await end();
          expectNextWaits();
          expect(f.sleepTimer.value, isNull);

          await f.handler.play();
          await pumpEventQueue();
          expect(f.handler.nowPlaying.value, next);
          expect(f.handler.status.value.playing, isTrue);
        },
      );

      test(
        'the player empties: the time goes on',
        () async {
          await f.handler.clearQueue();
          f.sleepTimer.start(const Duration(minutes: 5));
          await end();
          expect(f.handler.nowPlaying.value, isNull);
          expect(
            f.sleepTimer.value,
            isA<SleepCountdown>(),
          );
        },
      );
    },
  );
}
