/// A new [PodkastAudioHandler] on a fake audio backend for each test. The
/// podcast and the episodes of the player tests are here too.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart' show AudioPlayer;
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/audio_handler.dart';
import 'package:podkast/src/playback/audio_player.dart';
import 'package:podkast/src/playback/episode_player.dart';
import 'package:podkast/src/playback/listening_history.dart';
import 'package:podkast/src/playback/podcast_sound.dart';
import 'package:podkast/src/playback/sleep_timer.dart';
import 'package:shared_storage/settings.dart';

import 'fake_audio_platform.dart';

final podcast = Podcast(
  feedUrl: FeedUrl(
    Uri.parse(
      'https://example.com/feed.xml',
    ),
  ),
  title: 'Example Show',
);

/// Records the gains set.
class FakeLoudnessBoost implements LoudnessBoost {
  final gains = <BoostLevel>[];

  @override
  Future<void> setGain(BoostLevel boost) async {
    gains.add(boost);
  }
}

/// A player, its fake native backend and its listening history: new for
/// each test of the group that calls [HandlerFixture.setUp].
class HandlerFixture {
  /// Registers the set-up and tear-down of each test.
  factory HandlerFixture.setUp() {
    TestWidgetsFlutterBinding.ensureInitialized();
    final fixture = HandlerFixture._();
    setUp(fixture._create);
    tearDown(() async {
      fixture.sleepTimer.dispose();
      await fixture.handler.dispose();
    });
    return fixture;
  }

  HandlerFixture._();

  late FakeLoudnessBoost boost;
  late PodkastAudioHandler handler;
  late ListeningHistory history;
  late FakeJustAudioPlatform platform;

  /// The player of [handler].
  late AudioPlayer player;

  late SleepTimer sleepTimer;
  late PodcastSoundStore sounds;
  late HeldProgressStore store;

  /// The episode ends, and stays in the player until the test completes the
  /// answer: its record waits.
  Future<Completer<void>> holdAtEnd() async {
    final record = store.saveGate = Completer<void>();
    platform.player.complete();
    await pumpEventQueue();
    return record;
  }

  EpisodeKey key(Episode episode) {
    return PodcastEpisode(podcast, episode).key;
  }

  /// A player that leaves interruptions and the audio session alone.
  AudioPlayer newPlayer() {
    return createAudioPlayer(
      handleAudioSessionActivation: false,
      handleInterruptions: false,
    );
  }

  /// The time of [sleepTimer] is out: it stops the playback.
  Future<void> runOut() async {
    final stopped = Completer<void>();
    void onChange() {
      if (sleepTimer.value == null) stopped.complete();
    }

    sleepTimer.start(const Duration(seconds: 1));
    sleepTimer.addListener(onChange);
    await stopped.future;
    sleepTimer.removeListener(onChange);
    await pumpEventQueue();
  }

  void _create() {
    platform = FakeJustAudioPlatform();
    JustAudioPlatform.instance = platform;
    store = HeldProgressStore();
    history = ListeningHistory(store);
    sounds = PodcastSoundStore(MemorySettings());
    boost = FakeLoudnessBoost();
    sleepTimer = SleepTimer();
    player = newPlayer();
    handler = PodkastAudioHandler(
      boost: boost,
      history: history,
      player: player,
      sleepTimer: sleepTimer,
      sounds: sounds,
    );
    sleepTimer.follow(
      EpisodePlayer(
        caster: NoCaster(),
        playback: handler,
        sleepTimer: sleepTimer,
      ),
    );
  }
}

/// Its saves wait for [saveGate], if any.
class HeldProgressStore extends InMemoryProgressStore {
  Completer<void>? saveGate;

  @override
  Future<void> save(
    EpisodeKey key,
    EpisodeProgress progress,
  ) async {
    await saveGate?.future;
    await super.save(key, progress);
  }
}

Episode anEpisode(String idText) {
  return Episode(
    audioUrl: AudioUrl(
      Uri.parse(
        'https://example.com/$idText.mp3',
      ),
    ),
    guid: EpisodeId(idText),
    title: 'Episode $idText',
  );
}

/// just_audio advances the position by wall-clock time while playing.
Matcher around(Duration expected) {
  return isA<Duration>().having(
    (d) => (d - expected).inMilliseconds.abs(),
    'distance from $expected in ms',
    lessThan(500),
  );
}
