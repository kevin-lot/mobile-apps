/// The sleep timer with the real player, on the phone. On a speaker:
/// `cast_playback_test.dart`.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/playback.dart';

import 'handler_fixture.dart';

void main() {
  final f = HandlerFixture.setUp();
  final first = PodcastEpisode(podcast, anEpisode('a'));
  final next = PodcastEpisode(podcast, anEpisode('b'));

  /// [first] plays, and [next] waits in the queue.
  setUp(() async {
    await f.handler.playEpisode(first);
    await f.handler.addToQueue(next);
    await pumpEventQueue();
  });

  void expectStoppedOnFirst() {
    expect(f.sleepTimer.value, isNull);
    expect(f.handler.nowPlaying.value, first);
    expect(f.handler.status.value.playing, isFalse);
    expect(f.handler.upNext.value, [next]);
    expect(f.platform.player.loads, hasLength(1));
  }

  test('pauses after the listening time, not counted in pause', () async {
    f.sleepTimer.start(const Duration(minutes: 5));
    await f.sleepTimer.tick(const Duration(minutes: 3));
    expect(f.sleepTimer.value?.remaining, const Duration(minutes: 2));

    await f.handler.pause();
    await f.sleepTimer.tick(const Duration(minutes: 10));
    expect(f.sleepTimer.value?.remaining, const Duration(minutes: 2));

    await f.handler.play();
    await pumpEventQueue();
    await f.sleepTimer.tick(const Duration(minutes: 2));
    expectStoppedOnFirst();
  });

  test('a load does not count: the time ends in the next episode', () async {
    f.sleepTimer.start(const Duration(minutes: 5));
    final load = f.platform.player.loadGate = Completer<void>();
    f.platform.player.complete();
    await pumpEventQueue();
    await f.sleepTimer.tick(const Duration(minutes: 5));
    expect(f.sleepTimer.value?.remaining, const Duration(minutes: 5));

    load.complete();
    await pumpEventQueue();
    expect(f.handler.nowPlaying.value, next);
    expect(f.handler.status.value.playing, isTrue);
    await f.sleepTimer.tick(const Duration(minutes: 5));
    expect(f.sleepTimer.value, isNull);
    expect(f.handler.status.value.playing, isFalse);
  });

  test('the time since the last tick counts at the end: no next', () async {
    f.sleepTimer.start(const Duration(minutes: 5));
    // No tick comes before the end of the episode.
    f.now = f.now.add(const Duration(minutes: 5));
    f.platform.player.complete();
    await pumpEventQueue();
    expectStoppedOnFirst();
  });

  test('the time left goes on in the next episode', () async {
    f.sleepTimer.start(const Duration(minutes: 5));
    f.now = f.now.add(const Duration(minutes: 3));
    f.platform.player.complete();
    await pumpEventQueue();
    expect(f.handler.nowPlaying.value, next);
    expect(f.handler.status.value.playing, isTrue);
    expect(f.sleepTimer.value?.remaining, const Duration(minutes: 2));
  });

  test('the time is out during the record of the end: no next', () async {
    f.sleepTimer.start(const Duration(minutes: 5));
    final record = f.store.saveGate = Completer<void>();
    f.platform.player.complete();
    await pumpEventQueue();
    await f.sleepTimer.tick(const Duration(minutes: 5));

    record.complete();
    await pumpEventQueue();
    expectStoppedOnFirst();
  });

  test('the episode ends during the pause of the timer: no next', () async {
    f.sleepTimer.start(const Duration(minutes: 5));
    final paused = f.sleepTimer.tick(const Duration(minutes: 5));
    f.platform.player.complete();
    await paused;
    await pumpEventQueue();
    expectStoppedOnFirst();
  });

  test('end of episode: the time left follows the seeks and speed', () async {
    await f.handler.seek(const Duration(minutes: 20)); // 30 min episode.
    await pumpEventQueue();
    f.sleepTimer.startEndOfEpisode();
    expect(f.sleepTimer.value?.endOfEpisode, isTrue);
    expect(f.sleepTimer.value?.remaining, around(const Duration(minutes: 10)));

    await f.handler.setSpeed(2);
    await f.handler.seek(const Duration(minutes: 26));
    await pumpEventQueue();
    await f.sleepTimer.tick(const Duration(seconds: 1));
    // 4 minutes left at 2x = 2 minutes of listening.
    expect(f.sleepTimer.value?.remaining, around(const Duration(minutes: 2)));
  });

  test('end of episode: stops there, the next one waits', () async {
    f.sleepTimer.startEndOfEpisode();
    f.platform.player.complete();
    await pumpEventQueue();
    expectStoppedOnFirst();
    expect(f.handler.status.value.phase, PlayerPhase.completed);
  });

  test('end of episode: a tick at the end changes nothing', () async {
    f.sleepTimer.startEndOfEpisode();
    // The position gets to the end a little before the player says it.
    await f.handler.seek(f.platform.player.duration);
    await pumpEventQueue();
    await f.sleepTimer.tick(const Duration(seconds: 1));
    expect(f.sleepTimer.value?.remaining, Duration.zero);
    expect(f.handler.status.value.playing, isTrue);

    f.platform.player.complete();
    await f.sleepTimer.tick(const Duration(seconds: 1));
    await pumpEventQueue();
    expectStoppedOnFirst();
  });

  test('cancel: the next episode plays', () async {
    f.sleepTimer
      ..startEndOfEpisode()
      ..cancel();
    f.platform.player.complete();
    await pumpEventQueue();
    expect(f.handler.nowPlaying.value, next);
    expect(f.handler.status.value.playing, isTrue);
  });
}
