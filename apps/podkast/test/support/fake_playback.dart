/// A player that records calls instead of playing.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/listening_history.dart';
import 'package:podkast/src/playback/playback.dart';
import 'package:podkast/src/playback/podcast_sound.dart';
import 'package:podkast/src/playback/sleep_timer.dart';
import 'package:shared_storage/settings.dart';

/// In-memory [Playback] that records calls and updates state instantly.
class FakePlayback implements Playback {
  FakePlayback({ListeningHistory? history})
    : history = history ?? ListeningHistory(InMemoryProgressStore());

  final calls = <String>[];

  @override
  final ValueNotifier<PodcastEpisode?> nowPlaying = ValueNotifier(null);

  @override
  final ValueNotifier<PlaybackStatus> status = ValueNotifier(
    const PlaybackStatus(),
  );

  @override
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);

  @override
  final sounds = PodcastSoundStore(MemorySettings());

  @override
  final ValueNotifier<List<PodcastEpisode>> upNext = ValueNotifier(const []);

  @override
  final ValueNotifier<SleepTimerState?> sleepTimer = ValueNotifier(null);

  @override
  final ListeningHistory history;

  /// The speaker that plays in place of the phone, if any.
  RemotePlayer? remotePlayer;

  @override
  Future<void> addToQueue(PodcastEpisode item) async {
    calls.add('addToQueue ${item.episode.guid}');
    if (nowPlaying.value == null) return playEpisode(item);
    if (item == nowPlaying.value) return;
    upNext.value = [...upNext.value.where((i) => i != item), item];
  }

  @override
  void cancelSleepTimer() {
    calls.add('cancelSleepTimer');
    sleepTimer.value = null;
  }

  @override
  Future<void> changeSpeed(PlaybackSpeed speed) async {
    calls.add('changeSpeed $speed');
    if (nowPlaying.value case final current?) {
      await sounds.setSpeed(current.podcast.feedUrl, speed);
    }
    status.value = status.value.copyWith(speed: speed);
  }

  @override
  Future<void> clearQueue() async {
    calls.add('clearQueue');
    upNext.value = const [];
  }

  @override
  Future<void> markPlayed(PodcastEpisode item) async {
    calls.add('markPlayed ${item.episode.guid}');
    if (nowPlaying.value == item) {
      final queue = upNext.value;
      nowPlaying.value = queue.firstOrNull;
      upNext.value = queue.skip(1).toList();
      await history.markPlayed(item);
      return remotePlayer?.replaceWith(nowPlaying.value);
    }
    await history.markPlayed(item);
  }

  @override
  Future<void> moveInQueue(int from, int to) async {
    calls.add('moveInQueue $from $to');
    final items = [...upNext.value];
    items.insert(to, items.removeAt(from));
    upNext.value = items;
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    status.value = status.value.copyWith(playing: false);
  }

  @override
  Future<void> play() async {
    calls.add('play');
    status.value = status.value.copyWith(playing: true);
  }

  @override
  Future<void> playEpisode(PodcastEpisode next) async {
    calls.add('playEpisode ${next.episode.guid}');
    final current = nowPlaying.value;
    // Like the real player: an unfinished current episode goes first in the
    // queue, and the started one leaves it.
    final finished =
        current != null && (history.progressOf(current)?.isFinished ?? false);
    upNext.value = [
      if (current != null && current != next && !finished) current,
      ...upNext.value.where((i) => i != next && i != current),
    ];
    nowPlaying.value = next;
    position.value = Duration.zero;
    status.value = PlaybackStatus(
      duration: next.episode.duration,
      phase: PlayerPhase.ready,
      playing: true,
      speed: sounds.of(next.podcast.feedUrl).speed,
    );
  }

  @override
  Future<void> playFromQueue(int index) async {
    calls.add('playFromQueue $index');
    final picked = upNext.value[index];
    await playEpisode(picked);
    calls.removeLast(); // Keep 'playFromQueue' as the last call.
  }

  @override
  Future<void> playNext(PodcastEpisode item) async {
    calls.add('playNext ${item.episode.guid}');
    if (nowPlaying.value == null) return playEpisode(item);
    if (item == nowPlaying.value) return;
    upNext.value = [item, ...upNext.value.where((i) => i != item)];
  }

  @override
  Future<void> removeFromQueue(int index) async {
    calls.add('removeFromQueue $index');
    upNext.value = [...upNext.value]..removeAt(index);
  }

  @override
  void routeTo(RemotePlayer? remote) => remotePlayer = remote;

  @override
  Future<void> seek(Duration to) async {
    calls.add('seek ${to.inSeconds}');
    position.value = to;
  }

  @override
  Future<void> seekBy(Duration offset) async {
    calls.add('seekBy ${offset.inSeconds}');
    position.value += offset;
  }

  @override
  Future<void> setBoost(BoostLevel boost) async {
    calls.add('setBoost ${boost.db}');
    if (nowPlaying.value case final current?) {
      await sounds.setBoost(current.podcast.feedUrl, boost);
    }
  }

  @override
  void setSleepTimer(Duration duration) {
    calls.add('setSleepTimer ${duration.inMinutes}');
    sleepTimer.value = SleepTimerState(remaining: duration);
  }

  @override
  void setSleepTimerToEndOfEpisode() {
    calls.add('setSleepTimerToEndOfEpisode');
    sleepTimer.value = const SleepTimerState(
      endOfEpisode: true,
      remaining: Duration(minutes: 30),
    );
  }

  @override
  Future<void> skipToNext() async {
    calls.add('skipToNext');
    if (upNext.value.isEmpty) return;
    // Moving on: the current episode doesn't go back in the queue.
    nowPlaying.value = upNext.value.first;
    upNext.value = upNext.value.sublist(1);
    position.value = Duration.zero;
    status.value = status.value.copyWith(playing: true);
  }

  @override
  Future<void> stop() async {
    calls.add('stop');
    nowPlaying.value = null;
  }
}
