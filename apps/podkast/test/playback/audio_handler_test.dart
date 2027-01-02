/// The player: loading, progress, and the episode kept across runs.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/podcast_index_client.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/audio_handler.dart';
import 'package:podkast/src/playback/audio_player.dart';
import 'package:podkast/src/playback/playback.dart';
import 'package:podkast/src/playback/playback_failure.dart';
import 'package:podkast/src/playback/queue_store.dart';

import '../support/fake_audio_platform.dart';
import '../support/handler_fixture.dart';

void main() {
  final f = HandlerFixture.setUp();

  test(
    'plays an episode from the start when nothing is saved',
    () async {
      final episode = anEpisode('a');
      await f.handler.playEpisode(PodcastEpisode(podcast, episode));

      expect(
        f.platform.player.loads,
        [
          const AudioLoad(
            position: null,
            url: 'https://example.com/a.mp3',
          ),
        ],
      );
      expect(
        f.handler.nowPlaying.value?.episode,
        episode,
      );
      expect(f.handler.status.value.playing, isTrue);
      expect(
        f.handler.status.value.duration,
        const Duration(minutes: 30),
      );
    },
  );

  group(
    'an image of the podcasts folder',
    () {
      final ofFolder = Podcast(
        artworkUrl: ArtworkUrl(Uri.parse('content://folder/cover.jpg')),
        feedUrl: FeedUrl(Uri.parse('file:///music/Show')),
        title: 'Show',
      );

      PodkastAudioHandler handlerWith(ArtworkFile artworkFile) {
        final handler = PodkastAudioHandler(
          artworkFile: artworkFile,
          history: f.history,
          player: f.newPlayer(),
        );
        addTearDown(handler.dispose);
        return handler;
      }

      test(
        'the system gets the copy of the app',
        () async {
          final handler = handlerWith((_) async => File('/copies/a.image'));
          await handler.playEpisode(PodcastEpisode(ofFolder, anEpisode('a')));
          await pumpEventQueue();

          final item = handler.mediaItem.value;
          expect(item?.artUri, isNull);
          expect(
            item?.extras?['artCacheFile'],
            '/copies/a.image',
          );
          // The duration, known from the player, stays.
          expect(
            item?.duration,
            const Duration(minutes: 30),
          );
        },
      );

      test(
        'a late copy does not go on the next episode',
        () async {
          final copy = Completer<File?>();
          final handler = handlerWith((_) => copy.future);
          await handler.playEpisode(PodcastEpisode(ofFolder, anEpisode('a')));
          await handler.playEpisode(PodcastEpisode(podcast, anEpisode('b')));
          copy.complete(File('/copies/a.image'));
          await pumpEventQueue();

          final item = handler.mediaItem.value;
          expect(item?.title, 'Episode b');
          expect(item?.extras, {'guid': 'b'});
        },
      );

      test(
        'no copy: the episode plays without an image',
        () async {
          final handler = handlerWith((_) async => null);
          await handler.playEpisode(PodcastEpisode(ofFolder, anEpisode('a')));
          await pumpEventQueue();
          expect(handler.status.value.playing, isTrue);
          expect(
            handler.mediaItem.value?.extras,
            {'guid': 'a'},
          );
        },
      );
    },
  );

  test(
    'sends the User-Agent natively, without the local proxy',
    () async {
      await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));

      // A proxied load would point at http://127.0.0.1:<port>/ instead.
      expect(
        f.platform.player.loads.single.url,
        'https://example.com/a.mp3',
      );
      expect(
        f.platform.player.loadHeaders.single,
        {
          'User-Agent': PodcastIndexClient.userAgent,
        },
      );
    },
  );

  test(
    'system skip controls move by 10 s both ways',
    () async {
      await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
      await f.handler.pause();
      await f.handler.seek(const Duration(minutes: 5));

      await f.handler.fastForward();
      expect(
        f.handler.position.value,
        around(const Duration(minutes: 5, seconds: 10)),
      );
      await f.handler.rewind();
      expect(
        f.handler.position.value,
        around(const Duration(minutes: 5)),
      );
    },
  );

  test(
    'a skip that buffers is not a loading: the play button stays',
    () async {
      await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
      await pumpEventQueue();
      final loadings = <bool>[];
      f.handler.status.addListener(() => loadings.add(f.handler.status.value.isLoading));

      final gate = f.platform.player.seekGate = Completer<void>();
      final skips = [f.handler.fastForward(), f.handler.fastForward()];
      await pumpEventQueue();
      expect(
        f.handler.status.value.phase,
        PlayerPhase.loading,
      );
      expect(f.handler.status.value.playing, isTrue);

      gate.complete();
      await Future.wait(skips);
      await pumpEventQueue();
      expect(
        f.handler.status.value.phase,
        PlayerPhase.ready,
      );
      expect(loadings, isNot(contains(true)));

      // A wait for data with no skip still shows.
      f.platform.player.buffer();
      await pumpEventQueue();
      expect(f.handler.status.value.isLoading, isTrue);
    },
  );

  test(
    'a skip back from the end is not a loading',
    () async {
      await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
      await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode('b')));
      final record = await f.holdAtEnd();
      expect(
        f.handler.status.value.phase,
        PlayerPhase.completed,
      );
      final loadings = <bool>[];
      f.handler.status.addListener(() => loadings.add(f.handler.status.value.isLoading));

      final gate = f.platform.player.seekGate = Completer<void>();
      final skip = f.handler.rewind();
      await pumpEventQueue();
      expect(
        f.handler.status.value.phase,
        PlayerPhase.loading,
      );
      gate.complete();
      await pumpEventQueue();
      expect(loadings, isNot(contains(true)));
      record.complete();
      await skip;
      await pumpEventQueue();
    },
  );

  test(
    'a skip to the end does not hide the load of the next one',
    () async {
      await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
      final next = PodcastEpisode(podcast, anEpisode('b'));
      await f.handler.addToQueue(next);

      // As on Android: the player ends, and the seek stays open.
      f.platform.player.seekGate = Completer<void>();
      final load = f.platform.player.loadGate = Completer<void>();
      unawaited(f.handler.seek(const Duration(minutes: 30)));
      await pumpEventQueue();
      f.platform.player.complete();
      await pumpEventQueue();
      expect(f.handler.nowPlaying.value, next);
      expect(f.handler.status.value.isLoading, isTrue);

      load.complete();
      await pumpEventQueue();
      expect(
        f.handler.status.value.phase,
        PlayerPhase.ready,
      );
      expect(f.handler.status.value.seeking, isFalse);
    },
  );

  test(
    'a pause during a load: the episode stays in pause',
    () async {
      await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
      final next = PodcastEpisode(podcast, anEpisode('b'));
      final load = f.platform.player.loadGate = Completer<void>();
      final started = f.handler.playEpisode(next);
      await pumpEventQueue();
      // From the notification or a headset.
      await f.handler.pause();
      load.complete();
      await started;
      await pumpEventQueue();
      expect(f.handler.nowPlaying.value, next);
      expect(
        f.handler.status.value.phase,
        PlayerPhase.ready,
      );
      expect(f.handler.status.value.playing, isFalse);

      await f.handler.play();
      expect(f.handler.status.value.playing, isTrue);
    },
  );

  test(
    'play after a pause during a load: the episode plays',
    () async {
      await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
      final load = f.platform.player.loadGate = Completer<void>();
      final started = f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('b')));
      await pumpEventQueue();
      await f.handler.pause();
      await f.handler.play();
      load.complete();
      await started;
      await pumpEventQueue();
      expect(f.handler.status.value.playing, isTrue);
    },
  );

  test(
    'saves the position on pause and seek',
    () async {
      final episode = anEpisode('a');
      await f.handler.playEpisode(PodcastEpisode(podcast, episode));

      await f.handler.seek(const Duration(minutes: 12));
      expect(
        f.store.entries[f.key(episode)]?.position,
        around(const Duration(minutes: 12)),
      );

      await f.handler.pause();
      final saved = f.store.entries[f.key(episode)];
      expect(
        saved?.position,
        around(const Duration(minutes: 12)),
      );
      expect(
        saved?.duration,
        const Duration(minutes: 30),
      );
      expect(saved?.completed, isFalse);
    },
  );

  test(
    'saves the previous episode when switching',
    () async {
      final first = anEpisode('a');
      await f.handler.playEpisode(PodcastEpisode(podcast, first));
      await f.handler.seek(const Duration(minutes: 7));
      f.store.entries.clear(); // Only the save done by the switch counts.

      await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('b')));

      expect(
        f.store.entries[f.key(first)]?.position,
        around(const Duration(minutes: 7)),
      );
    },
  );

  test(
    'resumes from the saved position',
    () async {
      final episode = anEpisode('a');
      await f.history.record(
        PodcastEpisode(podcast, episode),
        duration: const Duration(minutes: 30),
        position: const Duration(minutes: 20),
      );

      await f.handler.playEpisode(PodcastEpisode(podcast, episode));

      expect(
        f.platform.player.loads.single.position,
        const Duration(minutes: 20),
      );
      expect(
        f.handler.position.value,
        around(const Duration(minutes: 20)),
      );
    },
  );

  test(
    'a finished episode started again loses its finished state',
    () async {
      final episode = anEpisode('a');
      await f.handler.playEpisode(PodcastEpisode(podcast, episode));
      f.platform.player.complete();
      await pumpEventQueue();
      expect(
        f.store.entries[f.key(episode)]?.isFinished,
        isTrue,
      );

      await f.handler.stop();
      await f.handler.playEpisode(PodcastEpisode(podcast, episode));

      final saved = f.store.entries[f.key(episode)];
      expect(saved?.isFinished, isFalse);
      expect(saved?.position, Duration.zero);
      expect(
        f.platform.players.last.loads.last.position,
        isNull,
      ); // From the start.
    },
  );

  test(
    'play on an ended episode starts it over (notification, headset)',
    () async {
      // At its end, before the next one.
      final episode = anEpisode('a');
      await f.handler.playEpisode(PodcastEpisode(podcast, episode));
      await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode('b')));
      final record = await f.holdAtEnd();
      expect(
        f.handler.status.value.phase,
        PlayerPhase.completed,
      );

      // What the notification's and the headset's Play button call.
      await f.handler.play();
      await pumpEventQueue();

      expect(
        f.platform.player.position,
        Duration.zero,
      );
      expect(
        f.handler.status.value.phase,
        isNot(PlayerPhase.completed),
      );
      record.complete();
      await pumpEventQueue();
    },
  );

  test(
    'records progress as soon as playback starts',
    () async {
      final episode = anEpisode('a');
      await f.handler.playEpisode(PodcastEpisode(podcast, episode));

      final saved = f.store.entries[f.key(episode)];
      expect(saved?.position, Duration.zero);
      expect(
        saved?.duration,
        const Duration(minutes: 30),
      );
      expect(saved?.completed, isFalse);
    },
  );

  test(
    'the last episode ends: played, out of the player, then from the '
    'start',
    () async {
      final episode = anEpisode('a');
      await f.handler.playEpisode(PodcastEpisode(podcast, episode));

      f.platform.player.complete();
      await pumpEventQueue();

      final saved = f.store.entries[f.key(episode)];
      expect(saved?.completed, isTrue);
      expect(saved?.isFinished, isTrue);
      // Nothing queued: no mini player, the seek bar at 0.
      expect(f.handler.nowPlaying.value, isNull);
      expect(f.handler.position.value, Duration.zero);
      expect(
        f.handler.status.value.phase,
        isNot(PlayerPhase.completed),
      );

      // A later pause must not overwrite the finished state.
      await f.handler.pause();
      expect(
        f.store.entries[f.key(episode)]?.completed,
        isTrue,
      );

      // Played again from a list: from the start.
      await f.handler.playEpisode(PodcastEpisode(podcast, episode));
      expect(
        f.platform.players.last.loads.last.position,
        isNull,
      );
    },
  );

  group(
    'paused for long',
    () {
      PodkastAudioHandler handler() {
        final quick = PodkastAudioHandler(
          history: f.history,
          player: createAudioPlayer(
            handleAudioSessionActivation: false,
            handleInterruptions: false,
          ),
          stopAfterPause: const Duration(milliseconds: 50),
        );
        addTearDown(quick.dispose);
        return quick;
      }

      test(
        'the player stops: the episode stays, Play loads it again',
        () async {
          final quick = handler();
          await quick.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await quick.seek(const Duration(minutes: 7));
          await quick.pause();

          await Future<void>.delayed(const Duration(milliseconds: 120));

          expect(
            quick.nowPlaying.value?.episode.guid,
            'a',
          );
          expect(
            quick.status.value.phase,
            PlayerPhase.idle,
          );
          // A stopped player loads again on a new native player.
          List<AudioLoad> loads() {
            return [
              for (final player in f.platform.players) ...player.loads,
            ];
          }

          final before = loads().length;
          await quick.play();
          expect(loads(), hasLength(before + 1));
          expect(
            loads().last.position,
            around(const Duration(minutes: 7)),
          );
        },
      );

      test(
        'playing again before: nothing stops',
        () async {
          final quick = handler();
          await quick.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await quick.pause();
          await quick.play();

          await Future<void>.delayed(const Duration(milliseconds: 120));

          expect(
            quick.status.value.phase,
            PlayerPhase.ready,
          );
          expect(quick.status.value.playing, isTrue);
        },
      );
    },
  );

  group(
    'an error while playing (a connection lost)',
    () {
      // After an error, just_audio loads again on a new native player.
      List<AudioLoad> loads() {
        return [
          for (final player in f.platform.players) ...player.loads,
        ];
      }

      test(
        'shows, pauses; Play loads it again',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await f.handler.seek(const Duration(minutes: 12));
          final before = loads().length;

          f.platform.players.last.fail();
          await pumpEventQueue();

          // No load of its own: the error stays to be seen.
          expect(loads(), hasLength(before));
          expect(
            f.handler.status.value.error,
            isA<PlaybackCut>().having((e) => e.cause, 'cause', 'Source error'),
          );
          expect(f.handler.status.value.playing, isFalse);

          await f.handler.play();
          expect(loads(), hasLength(before + 1));
          expect(
            loads().last.position,
            around(const Duration(minutes: 12)),
          );
          expect(f.handler.status.value.error, isNull);
        },
      );
    },
  );

  group(
    'last episode',
    () {
      test(
        'is restored paused at its saved position, loaded on play',
        () async {
          final queueStore = InMemoryQueueStore();
          final first = PodkastAudioHandler(
            history: f.history,
            player: createAudioPlayer(
              handleAudioSessionActivation: false,
              handleInterruptions: false,
            ),
            queueStore: queueStore,
          );
          await first.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await first.seek(const Duration(minutes: 12));
          await first.pause();
          await first.dispose();

          // Next app start.
          final restored = PodkastAudioHandler(
            history: f.history,
            player: createAudioPlayer(
              handleAudioSessionActivation: false,
              handleInterruptions: false,
            ),
            queueStore: queueStore,
          );
          addTearDown(restored.dispose);
          final loadsBefore = f.platform.players.last.loads.length;
          await restored.loadQueue();

          expect(
            restored.nowPlaying.value?.episode.guid,
            'a',
          );
          expect(restored.status.value.playing, isFalse);
          expect(
            restored.position.value,
            around(const Duration(minutes: 12)),
          );
          expect(
            restored.status.value.duration,
            const Duration(minutes: 30),
          );
          // Nothing loaded until played.
          expect(
            f.platform.players.last.loads,
            hasLength(loadsBefore),
          );

          await restored.play();
          expect(
            f.platform.players.last.loads.last.url,
            'https://example.com/a.mp3',
          );
          expect(
            f.platform.players.last.loads.last.position,
            around(const Duration(minutes: 12)),
          );
          expect(restored.status.value.playing, isTrue);
        },
      );

      test(
        'restored, a seek before play moves where play starts',
        () async {
          final queueStore = InMemoryQueueStore();
          final first = PodkastAudioHandler(
            history: f.history,
            player: createAudioPlayer(
              handleAudioSessionActivation: false,
              handleInterruptions: false,
            ),
            queueStore: queueStore,
          );
          await first.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await first.seek(const Duration(minutes: 12));
          await first.pause();
          await first.dispose();

          final restored = PodkastAudioHandler(
            history: f.history,
            player: createAudioPlayer(
              handleAudioSessionActivation: false,
              handleInterruptions: false,
            ),
            queueStore: queueStore,
          );
          addTearDown(restored.dispose);
          await restored.loadQueue();
          final loadsBefore = f.platform.players.last.loads.length;

          await restored.seek(const Duration(minutes: 20));
          expect(
            restored.position.value,
            const Duration(minutes: 20),
          );
          // The notification shows it too.
          expect(
            restored.playbackState.value.updatePosition,
            const Duration(minutes: 20),
          );
          // Still nothing loaded: the seek only moves the saved position.
          expect(
            f.platform.players.last.loads,
            hasLength(loadsBefore),
          );

          await restored.play();
          expect(
            f.platform.players.last.loads.last.position,
            around(const Duration(minutes: 20)),
          );
        },
      );

      test(
        'restored, 10 s skips count from the saved position',
        () async {
          final queueStore = InMemoryQueueStore();
          final item = PodcastEpisode(podcast, anEpisode('a'));
          await queueStore.saveCurrent(item);
          await f.history.record(
            item,
            duration: const Duration(minutes: 30),
            position: const Duration(minutes: 12),
          );
          final restored = PodkastAudioHandler(
            history: f.history,
            player: f.newPlayer(),
            queueStore: queueStore,
          );
          addTearDown(restored.dispose);
          await restored.loadQueue();

          await restored.fastForward();
          expect(
            restored.position.value,
            const Duration(minutes: 12, seconds: 10),
          );
          await restored.rewind();
          await restored.rewind();
          expect(
            restored.position.value,
            const Duration(minutes: 11, seconds: 50),
          );
          // Not past the end.
          await restored.seekBy(const Duration(hours: 1));
          expect(
            restored.position.value,
            const Duration(minutes: 30),
          );
        },
      );

      test(
        'restored, a seek near the end plays from there',
        () async {
          final queueStore = InMemoryQueueStore();
          final first = PodkastAudioHandler(
            history: f.history,
            player: createAudioPlayer(
              handleAudioSessionActivation: false,
              handleInterruptions: false,
            ),
            queueStore: queueStore,
          );
          await first.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await first.seek(const Duration(minutes: 12));
          await first.pause();
          await first.dispose();

          final restored = PodkastAudioHandler(
            history: f.history,
            player: createAudioPlayer(
              handleAudioSessionActivation: false,
              handleInterruptions: false,
            ),
            queueStore: queueStore,
          );
          addTearDown(restored.dispose);
          await restored.loadQueue();

          // The last seconds of the 30 minutes: not marked played.
          const nearEnd = Duration(minutes: 29, seconds: 55);
          await restored.seek(nearEnd);
          expect(
            f.history.progressOf(PodcastEpisode(podcast, anEpisode('a')))?.isFinished,
            isFalse,
          );

          await restored.play();
          expect(
            f.platform.players.last.loads.last.position,
            around(nearEnd),
          );
        },
      );

      test(
        'a restored queue never repeats an episode or the current one',
        () async {
          PodcastEpisode item(String idText) {
            return PodcastEpisode(podcast, anEpisode(idText));
          }

          final queueStore = InMemoryQueueStore()
            ..current = item('a')
            ..saved = [item('b'), item('a'), item('c'), item('b')];
          final restored = PodkastAudioHandler(
            history: f.history,
            player: createAudioPlayer(
              handleAudioSessionActivation: false,
              handleInterruptions: false,
            ),
            queueStore: queueStore,
          );
          addTearDown(restored.dispose);

          await restored.loadQueue();

          expect(
            restored.nowPlaying.value?.episode.guid,
            'a',
          );
          expect(
            restored.upNext.value.map((i) => i.episode.guid),
            ['b', 'c'],
          );
        },
      );

      test(
        'stop (notification dismissed) keeps the episode, paused',
        () async {
          final queueStore = InMemoryQueueStore();
          final first = PodkastAudioHandler(
            history: f.history,
            player: createAudioPlayer(
              handleAudioSessionActivation: false,
              handleInterruptions: false,
            ),
            queueStore: queueStore,
          );
          addTearDown(first.dispose);
          final episode = anEpisode('a');
          await first.playEpisode(PodcastEpisode(podcast, episode));
          await first.seek(const Duration(minutes: 3));
          await first.stop();

          // Still in the mini player, at its saved position, and after a
          // restart too.
          expect(
            first.nowPlaying.value?.episode.guid,
            'a',
          );
          expect(first.position.value.inSeconds, 180);
          expect(first.status.value.playing, isFalse);
          expect(queueStore.current?.episode.guid, 'a');

          // Playing loads it again, from there.
          // (The first load was from the start: this one is the reload.)
          await first.play();
          expect(
            f.platform.players.last.loads.last.position?.inSeconds,
            180,
          );
        },
      );
    },
  );
}
