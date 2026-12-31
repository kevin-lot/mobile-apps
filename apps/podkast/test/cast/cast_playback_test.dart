/// The real player during a cast: only the speaker plays.
library;

import 'dart:async';

import 'package:audio_service/audio_service.dart' show AudioProcessingState;
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/cast/cast_sync.dart';
import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/episode_player.dart';
import 'package:podkast/src/playback/playback.dart';
import 'package:shared_result/testing.dart';

import '../playback/handler_fixture.dart';
import '../support/fake_cast.dart';
import '../support/fixtures.dart';

void main() {
  const kitchen = CastTarget(id: SpeakerId('k'), name: 'Kitchen');
  final f = HandlerFixture.setUp();
  final first = PodcastEpisode(podcast, anEpisode('a'));
  final other = PodcastEpisode(podcast, anEpisode('b'));
  late FakeCaster caster;

  /// The speaker plays [first] at 30:00, handed over at 5:00.
  setUp(() async {
    caster = FakeCaster();
    final sync = CastSync(
      caster: caster,
      playback: f.handler,
      sleepTimer: f.sleepTimer,
    )..start();
    f.sleepTimer.follow(EpisodePlayer(caster: caster, playback: f.handler));
    addTearDown(sync.dispose);
    await f.handler.playEpisode(first);
    await f.handler.seek(const Duration(minutes: 5));
    await f.handler.pause();
    valueOf(await caster.cast(kitchen, first, const Duration(minutes: 5)));
    // Its last save is less than 5 s old.
    caster
      ..advanceTo(const Duration(minutes: 30))
      ..advanceTo(const Duration(minutes: 30, seconds: 2));
    await pumpEventQueue();
  });

  test('another episode plays on the speaker, not on the phone', () async {
    await f.history.record(other, position: const Duration(minutes: 7));
    await f.handler.playEpisode(other);
    await pumpEventQueue();

    expect(f.handler.status.value.playing, isFalse);
    expect(f.handler.nowPlaying.value, other);
    expect(caster.calls.last, 'cast Kitchen 420');
    expect(caster.item, other);
    // The first one waits, where the speaker left it.
    expect(f.handler.upNext.value, [first]);
    expect(
      f.history.progressOf(first)?.position,
      const Duration(minutes: 30, seconds: 2),
    );
  });

  test('a queued episode plays on the speaker', () async {
    await f.handler.addToQueue(other);
    await f.handler.playFromQueue(0);
    await pumpEventQueue();

    expect(f.handler.status.value.playing, isFalse);
    expect(caster.item, other);
    expect(f.handler.upNext.value, [first]);
  });

  test('the notification stays when the speaker changes of episode', () async {
    final states = <AudioProcessingState>{};
    final subscription = f.handler.playbackState.listen(
      (state) => states.add(state.processingState),
    );
    addTearDown(subscription.cancel);

    await f.handler.playEpisode(other);
    await pumpEventQueue();
    // At its end, [first] comes from the queue.
    caster.finish();
    await pumpEventQueue();

    expect(caster.item, first);
    expect(f.handler.status.value.playing, isFalse);
    expect(f.handler.status.value.phase, PlayerPhase.ready);
    // Android then stops the service.
    expect(states, isNot(contains(AudioProcessingState.idle)));
  });

  test('the play button of the notification starts the speaker', () async {
    await caster.pause();
    await f.handler.play();
    await pumpEventQueue();

    expect(f.handler.status.value.playing, isFalse);
    expect(caster.calls.last, 'play');
    expect(caster.isPlaying, isTrue);
  });

  test(
    'started on the phone while the speaker connects: it goes there',
    () async {
      await caster.stopCasting();
      await f.handler.playEpisode(other);
      valueOf(await caster.cast(kitchen, first, Duration.zero));
      await pumpEventQueue();

      expect(f.handler.status.value.playing, isFalse);
      expect(f.handler.nowPlaying.value, other);
      expect(caster.item, other);
    },
  );

  test('two taps on an episode load it once on the speaker', () async {
    final loads = caster.calls.where((call) => call.startsWith('cast')).length;
    await Future.wait([
      f.handler.playEpisode(other),
      f.handler.playEpisode(other),
    ]);
    await pumpEventQueue();

    expect(
      caster.calls.where((call) => call.startsWith('cast')),
      hasLength(loads + 1),
    );
  });

  test('the cast stopped during a load: the phone stays silent', () async {
    final loading = caster.loading = Completer<void>();
    final tap = f.handler.playEpisode(other);
    await pumpEventQueue();
    await caster.stopCasting();
    loading.complete();
    await tap;
    await pumpEventQueue();

    expect(caster.isCasting, isFalse);
    expect(f.handler.status.value.playing, isFalse);
  });

  test(
    'another episode during a load: the speaker plays the last one',
    () async {
      final loading = caster.loading = Completer<void>();
      final third = PodcastEpisode(podcast, anEpisode('c'));
      final taps = [f.handler.playEpisode(other)];
      await pumpEventQueue();
      taps.add(f.handler.playEpisode(third));
      await pumpEventQueue();
      loading.complete();
      await Future.wait(taps);
      await pumpEventQueue();

      expect(caster.item, third);
      expect(f.handler.nowPlaying.value, third);
      expect(f.handler.status.value.playing, isFalse);
    },
  );

  group('marked as played during a cast:', () {
    /// The speaker still reports [first] for a moment.
    Future<void> mark() async {
      final loading = caster.loading = Completer<void>();
      final marked = f.handler.markPlayed(first);
      caster.advanceTo(const Duration(minutes: 31));
      await pumpEventQueue();
      loading.complete();
      await marked;
      await pumpEventQueue();
    }

    test('the next episode plays on the speaker', () async {
      await f.handler.addToQueue(other);
      await mark();

      expect(f.history.progressOf(first)?.isFinished, isTrue);
      expect(f.handler.nowPlaying.value, other);
      expect(caster.item, other);
      expect(caster.isPlaying, isTrue);
      expect(f.handler.status.value.playing, isFalse);
    });

    test('the next episode waits on a speaker in pause', () async {
      await f.handler.addToQueue(other);
      await caster.pause();
      await mark();

      expect(f.history.progressOf(first)?.isFinished, isTrue);
      expect(caster.item, other);
      expect(caster.isPlaying, isFalse);
    });

    test('an episode started meanwhile on a speaker in pause plays', () async {
      final third = PodcastEpisode(podcast, anEpisode('c'));
      await f.handler.addToQueue(other);
      await caster.pause();
      final loading = caster.loading = Completer<void>();
      await f.handler.markPlayed(first);
      final tap = f.handler.playEpisode(third);
      await pumpEventQueue();
      loading.complete();
      await tap;
      await pumpEventQueue();

      expect(caster.item, third);
      expect(caster.isPlaying, isTrue);
    });

    test('nothing in the queue: the cast ends', () async {
      await mark();

      expect(f.history.progressOf(first)?.isFinished, isTrue);
      expect(f.handler.nowPlaying.value, isNull);
      expect(caster.isCasting, isFalse);
    });
  });

  group('sleep timer', () {
    test('pauses the speaker after the set listening time', () async {
      f.sleepTimer.start(const Duration(minutes: 5));
      await f.sleepTimer.tick(const Duration(minutes: 3));
      expect(f.sleepTimer.value?.remaining, const Duration(minutes: 2));

      // A pause on the speaker does not count.
      await caster.pause();
      await f.sleepTimer.tick(const Duration(minutes: 10));
      expect(f.sleepTimer.value?.remaining, const Duration(minutes: 2));

      await caster.play();
      await f.sleepTimer.tick(const Duration(minutes: 2));
      expect(f.sleepTimer.value, isNull);
      expect(caster.calls.last, 'pause');
      expect(caster.isPlaying, isFalse);
    });

    test('the time since the last tick counts at the end', () async {
      await f.handler.addToQueue(other);
      f.sleepTimer.start(const Duration(minutes: 5));
      f.now = f.now.add(const Duration(minutes: 5));

      caster.finish();
      await pumpEventQueue();

      expect(f.sleepTimer.value, isNull);
      expect(caster.isCasting, isFalse);
      expect(f.handler.nowPlaying.value, other);
      expect(f.handler.status.value.playing, isFalse);
    });

    test('end of episode: the cast ends, the next one waits', () async {
      await f.handler.addToQueue(other);
      f.sleepTimer.startEndOfEpisode();
      // The speaker is at 30:02 of 42:00.
      expect(
        f.sleepTimer.value?.remaining,
        const Duration(minutes: 11, seconds: 58),
      );
      final loads = f.platform.player.loads.length;

      caster.finish();
      await pumpEventQueue();

      expect(f.sleepTimer.value, isNull);
      expect(f.history.progressOf(first)?.isFinished, isTrue);
      expect(caster.isCasting, isFalse);
      expect(caster.calls.last, 'stopCasting');
      expect(f.handler.nowPlaying.value, other);
      expect(f.handler.status.value.playing, isFalse);
      expect(f.platform.player.loads, hasLength(loads));
    });
  });

  test('the cast ends from the speaker: the phone has its position', () async {
    caster.leave();
    await pumpEventQueue();

    const at = Duration(minutes: 30, seconds: 2);
    expect(f.handler.position.value, around(at));
    expect(f.handler.status.value.playing, isFalse);
    expect(f.history.progressOf(first)?.position, around(at));
  });

  test('a speaker has an episode when it no longer reports the one before', () {
    expect(hasLoaded(null, asked: 'b', before: 'a'), isFalse);
    expect(hasLoaded('a', asked: 'b', before: 'a'), isFalse);
    expect(hasLoaded('b', asked: 'b', before: 'a'), isTrue);
    expect(hasLoaded('its-own-name', asked: 'b', before: 'a'), isTrue);
    expect(hasLoaded('b', asked: 'b', before: 'b'), isTrue);
  });

  test('a file on the phone: the cast ends, and the phone plays it', () async {
    final local = PodcastEpisode(localShow.podcast, localShow.episodes.single);
    await f.handler.playEpisode(local);
    await pumpEventQueue();

    expect(caster.isCasting, isFalse);
    expect(f.handler.nowPlaying.value, local);
    expect(f.handler.status.value.playing, isTrue);
  });

  test('the speaker refuses the episode: the phone plays it', () async {
    caster.failNextCast = true;
    await f.handler.playEpisode(other);
    await pumpEventQueue();

    expect(caster.isCasting, isFalse);
    expect(f.handler.nowPlaying.value, other);
    expect(f.handler.status.value.playing, isTrue);
  });
}
