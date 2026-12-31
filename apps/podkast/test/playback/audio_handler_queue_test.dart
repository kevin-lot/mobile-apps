/// The player's queue, and what follows an episode marked as played.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/audio_handler.dart';
import 'package:podkast/src/playback/audio_player.dart';
import 'package:podkast/src/playback/next_preloader.dart';
import 'package:podkast/src/playback/queue_store.dart';

import 'handler_fixture.dart';

/// A [handler] with its own [preloader].
extension type const _Preloading._(
  ({PodkastAudioHandler handler, NextPreloader preloader}) _value,
) {
  const _Preloading({
    required PodkastAudioHandler handler,
    required NextPreloader preloader,
  }) : this._((handler: handler, preloader: preloader));

  PodkastAudioHandler get handler {
    return _value.handler;
  }

  NextPreloader get preloader {
    return _value.preloader;
  }
}

void main() {
  final f = HandlerFixture.setUp();

  group(
    'queue',
    () {
      test(
        'chains the next queued episode when one ends',
        () async {
          final a = anEpisode('a'), b = anEpisode('b'), c = anEpisode('c');
          await f.handler.playEpisode(PodcastEpisode(podcast, a));
          await f.handler.addToQueue(PodcastEpisode(podcast, b));
          await f.handler.addToQueue(PodcastEpisode(podcast, c));
          await f.handler.playNext(PodcastEpisode(podcast, c)); // Moves c first.
          expect(
            f.handler.upNext.value.map((i) => i.episode),
            [c, b],
          );

          f.platform.player.complete();
          await pumpEventQueue();

          expect(
            f.store.entries[f.key(a)]?.completed,
            isTrue,
          );
          expect(f.handler.nowPlaying.value?.episode, c);
          expect(
            f.platform.player.loads.last.url,
            'https://example.com/c.mp3',
          );
          expect(
            f.handler.upNext.value.map((i) => i.episode),
            [b],
          );
          // Still "playing" across the change: no pause, so Android keeps the
          // foreground service and its wake lock with the screen off.
          expect(f.handler.status.value.playing, isTrue);
        },
      );

      test(
        'starting an episode takes it out of the queue and puts the '
        'current one first',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('x')));
          await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode('a')));
          await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode('b')));

          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('b')));
          expect(
            f.handler.nowPlaying.value?.episode.guid,
            'b',
          );
          expect(
            f.handler.upNext.value.map((i) => i.episode.guid),
            ['x', 'a'],
          );

          // An episode not in the queue: same, current goes first.
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('z')));
          expect(
            f.handler.upNext.value.map((i) => i.episode.guid),
            [
              'b',
              'x',
              'a',
            ],
          );
        },
      );

      test(
        'a finished episode is not requeued when starting another',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('x')));
          f.platform.player.complete(); // Empty queue: stops at the end.
          await pumpEventQueue();

          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('y')));
          expect(f.handler.upNext.value, isEmpty);
        },
      );

      test(
        'an episode marked played in a list is not requeued',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('x')));
          await f.history.markPlayed(PodcastEpisode(podcast, anEpisode('x')));

          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('y')));
          expect(f.handler.upNext.value, isEmpty);
        },
      );

      test(
        'an episode that failed is not requeued',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('x')));
          f.platform.players.last.fail();
          await pumpEventQueue();

          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('y')));
          expect(f.handler.upNext.value, isEmpty);
        },
      );

      test(
        'an episode at its end is not requeued, also when unplayed',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('x')));
          await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode('a')));
          // The sleep timer keeps x in the player, at its end.
          f.sleepTimer.startEndOfEpisode();
          f.platform.player.complete();
          await pumpEventQueue();
          // Only the end in the player tells that x needs no resuming.
          await f.history.markUnplayed(PodcastEpisode(podcast, anEpisode('x')));

          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('y')));
          expect(
            f.handler.upNext.value.map((i) => i.episode.guid),
            ['a'],
          );
        },
      );

      test(
        '"next" moves on without requeueing the current episode',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('x')));
          await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode('a')));
          await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode('b')));

          await f.handler.skipToNext();
          expect(
            f.handler.nowPlaying.value?.episode.guid,
            'a',
          );
          expect(
            f.handler.upNext.value.map((i) => i.episode.guid),
            ['b'],
          );
        },
      );

      test(
        'reorders, removes and clears',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('x')));
          for (final id in ['a', 'b', 'c']) {
            await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode(id)));
          }
          await f.handler.moveInQueue(from: 2, to: 0);
          expect(
            f.handler.upNext.value.map((i) => i.episode.guid),
            [
              'c',
              'a',
              'b',
            ],
          );
          await f.handler.removeFromQueue(1);
          expect(
            f.handler.upNext.value.map((i) => i.episode.guid),
            ['c', 'b'],
          );
          await f.handler.clearQueue();
          expect(f.handler.upNext.value, isEmpty);
        },
      );

      test(
        'playing from the queue puts the current episode first',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await f.handler.seek(const Duration(minutes: 7));
          for (final id in ['b', 'c']) {
            await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode(id)));
          }

          await f.handler.playFromQueue(1); // c

          expect(
            f.handler.nowPlaying.value?.episode.guid,
            'c',
          );
          expect(
            f.handler.upNext.value.map((i) => i.episode.guid),
            ['a', 'b'],
          );
          // a's position was saved, so it resumes there when its turn comes.
          expect(
            f.store.entries[f.key(anEpisode('a'))]?.position,
            around(const Duration(minutes: 7)),
          );

          await f.handler.skipToNext();
          expect(
            f.handler.nowPlaying.value?.episode.guid,
            'a',
          );
          expect(
            f.platform.player.loads.last.position,
            around(const Duration(minutes: 7)),
          );
        },
      );

      test(
        'a finished episode is not put back in the queue',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode('b')));
          await f.handler.removeFromQueue(0);
          f.platform.player.complete(); // Ends with an empty queue.
          await pumpEventQueue();
          await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode('b')));

          await f.handler.playFromQueue(0);

          expect(
            f.handler.nowPlaying.value?.episode.guid,
            'b',
          );
          expect(f.handler.upNext.value, isEmpty);
        },
      );

      test(
        'with nothing in the player, queueing plays directly',
        () async {
          await f.handler.addToQueue(PodcastEpisode(podcast, anEpisode('a')));
          expect(
            f.handler.nowPlaying.value?.episode.guid,
            'a',
          );
          expect(f.handler.upNext.value, isEmpty);
          expect(
            f.platform.player.loads.single.url,
            'https://example.com/a.mp3',
          );

          await f.handler.playNext(PodcastEpisode(podcast, anEpisode('b'))); // Now it queues.
          expect(
            f.handler.upNext.value.map((i) => i.episode.guid),
            ['b'],
          );
        },
      );

      test(
        'the queue empty at the end: the player empties',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          f.platform.player.complete();
          await pumpEventQueue();
          expect(f.handler.nowPlaying.value, isNull);
          expect(f.handler.status.value.playing, isFalse);
          expect(f.platform.player.loads, hasLength(1));
        },
      );
    },
  );

  group(
    'marking the episode in the player as played',
    () {
      test(
        'playing: the next queued one plays in its place',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await f.handler.playNext(PodcastEpisode(podcast, anEpisode('b')));
          await f.handler.seek(const Duration(minutes: 3));

          await f.handler.markPlayed(PodcastEpisode(podcast, anEpisode('a')));

          expect(
            f.handler.nowPlaying.value?.episode.guid,
            'b',
          );
          expect(f.handler.status.value.playing, isTrue);
          expect(f.handler.upNext.value, isEmpty);
          // Not undone by the position saved on the way out.
          expect(
            f.history.progressOf(PodcastEpisode(podcast, anEpisode('a')))?.isFinished,
            isTrue,
          );
        },
      );

      test(
        'paused: the next one waits, paused',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await f.handler.playNext(PodcastEpisode(podcast, anEpisode('b')));
          await f.handler.pause();

          await f.handler.markPlayed(PodcastEpisode(podcast, anEpisode('a')));

          expect(
            f.handler.nowPlaying.value?.episode.guid,
            'b',
          );
          expect(f.handler.status.value.playing, isFalse);
          expect(f.handler.upNext.value, isEmpty);
          await f.handler.play();
          // Stopped: just_audio made a new native player for b.
          expect(
            f.platform.players.last.loads.last.url,
            'https://example.com/b.mp3',
          );
        },
      );

      test(
        'nothing queued: the player empties, for good',
        () async {
          final queueStore = InMemoryQueueStore();
          final player = PodkastAudioHandler(
            history: f.history,
            player: createAudioPlayer(
              handleAudioSessionActivation: false,
              handleInterruptions: false,
            ),
            queueStore: queueStore,
          );
          addTearDown(player.dispose);
          await player.playEpisode(PodcastEpisode(podcast, anEpisode('a')));

          await player.markPlayed(PodcastEpisode(podcast, anEpisode('a')));

          expect(player.nowPlaying.value, isNull);
          expect(player.status.value.playing, isFalse);
          expect(player.mediaItem.value, isNull);
          expect(queueStore.current, isNull);
          expect(
            f.history.progressOf(PodcastEpisode(podcast, anEpisode('a')))?.isFinished,
            isTrue,
          );
        },
      );

      test(
        'another episode: only marked, the player carries on',
        () async {
          await f.handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));

          await f.handler.markPlayed(PodcastEpisode(podcast, anEpisode('z')));

          expect(
            f.handler.nowPlaying.value?.episode.guid,
            'a',
          );
          expect(f.handler.status.value.playing, isTrue);
          expect(
            f.history.progressOf(PodcastEpisode(podcast, anEpisode('z')))?.isFinished,
            isTrue,
          );
        },
      );
    },
  );

  group(
    'the next episode, fetched before its turn',
    () {
      late Directory temp;
      late List<Uri> fetched;
      setUp(() {
        temp = Directory.systemTemp.createTempSync('preload_test');
        fetched = [];
      });
      tearDown(() => temp.deleteSync(recursive: true));

      /// A player that fetches the next episode in the last [before].
      _Preloading preloading(Duration before) {
        final preloader = NextPreloader(
          directory: Directory(temp.path),
          httpClient: MockClient((request) async {
            fetched.add(request.url);
            return http.Response('audio', 200);
          }),
        );
        final handler = PodkastAudioHandler(
          history: f.history,
          player: f.newPlayer(),
          preloadBefore: before,
          preloader: preloader,
        );
        addTearDown(handler.dispose);
        return _Preloading(handler: handler, preloader: preloader);
      }

      test(
        'near the end, the next one is fetched, then plays from its '
        'file',
        () async {
          // 30-minute episodes: always in the last hour.
          final _Preloading(:handler, :preloader) = preloading(const Duration(hours: 1));
          await handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await handler.addToQueue(PodcastEpisode(podcast, anEpisode('b')));

          await Future<void>.delayed(const Duration(milliseconds: 400));
          await preloader.pending;
          expect(fetched, [anEpisode('b').audioUrl]);

          f.platform.players.last.complete();
          await pumpEventQueue();

          expect(
            handler.nowPlaying.value?.episode,
            anEpisode('b'),
          );
          final loaded = Uri.parse(f.platform.players.last.loads.last.url);
          expect(loaded.isScheme('file'), isTrue);
          expect(
            File.fromUri(loaded).readAsStringSync(),
            'audio',
          );
        },
      );

      test(
        'the next one is in the podcasts folder: nothing to fetch',
        () async {
          final url = AudioUrl(
            Uri.parse(
              'content://folder/document/b.mp3',
            ),
          );
          final handler = PodkastAudioHandler(
            audioUriFor: (item) => item.episode.guid == anEpisode('b').guid ? url : item.episode.audioUrl,
            history: f.history,
            player: f.newPlayer(),
            preloadBefore: const Duration(hours: 1),
            preloader: NextPreloader(
              directory: Directory(temp.path),
              httpClient: MockClient((request) async {
                fetched.add(request.url);
                return http.Response('audio', 200);
              }),
            ),
          );
          addTearDown(handler.dispose);
          await handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await handler.addToQueue(PodcastEpisode(podcast, anEpisode('b')));
          await Future<void>.delayed(const Duration(milliseconds: 400));
          expect(fetched, isEmpty);

          f.platform.players.last.complete();
          await pumpEventQueue();
          expect(
            f.platform.players.last.loads.last.url,
            '$url',
          );
        },
      );

      test(
        'the next one leaves the queue: its fetch stops',
        () async {
          final body = StreamController<List<int>>();
          addTearDown(body.close);
          final preloader = NextPreloader(
            directory: Directory(temp.path),
            httpClient: MockClient.streaming((request, _) async => http.StreamedResponse(body.stream, 200)),
          );
          final handler = PodkastAudioHandler(
            history: f.history,
            player: f.newPlayer(),
            preloadBefore: const Duration(hours: 1),
            preloader: preloader,
          );
          addTearDown(handler.dispose);
          await handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await handler.addToQueue(PodcastEpisode(podcast, anEpisode('b')));
          await Future<void>.delayed(const Duration(milliseconds: 400));
          expect(
            preloader.fetching?.episode,
            anEpisode('b'),
          );

          await handler.removeFromQueue(0);
          await Future<void>.delayed(const Duration(milliseconds: 400));
          body.add([1]);
          await preloader.pending;

          expect(preloader.fetching, isNull);
          expect(temp.listSync(), isEmpty);
        },
      );

      test(
        'far from the end, nothing is fetched: it streams',
        () async {
          final _Preloading(:handler) = preloading(const Duration(minutes: 1));
          await handler.playEpisode(PodcastEpisode(podcast, anEpisode('a')));
          await handler.addToQueue(PodcastEpisode(podcast, anEpisode('b')));

          await Future<void>.delayed(const Duration(milliseconds: 400));
          f.platform.players.last.complete();
          await pumpEventQueue();

          expect(fetched, isEmpty);
          expect(
            f.platform.players.last.loads.last.url,
            'https://example.com/b.mp3',
          );
        },
      );
    },
  );
}
