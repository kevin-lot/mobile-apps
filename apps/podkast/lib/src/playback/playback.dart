import 'package:flutter/foundation.dart';

import '../models/podcast_episode.dart';
import 'listening_history.dart';
import 'playback_failure.dart';
import 'podcast_sound.dart';
import 'sleep_timer.dart';

/// What the UI needs from the audio player.
abstract interface class Playback {
  /// Saved listening progress, updated as episodes play.
  ListeningHistory get history;

  ValueListenable<PodcastEpisode?> get nowPlaying;

  /// Updated several times per second while playing.
  ValueListenable<Duration> get position;

  /// The running sleep timer, if any.
  ValueListenable<SleepTimerState?> get sleepTimer;

  /// Each podcast's speed and boost, applied to its episodes.
  PodcastSoundStore get sounds;

  ValueListenable<PlaybackStatus> get status;

  /// Episodes to play after the current one, in order.
  ValueListenable<List<PodcastEpisode>> get upNext;

  /// Adds to the end of the queue (moving it there if already queued).
  /// With nothing in the player, plays it instead.
  Future<void> addToQueue(PodcastEpisode item);

  void cancelSleepTimer();

  /// The speed, kept for the podcast playing.
  Future<void> changeSpeed(PlaybackSpeed speed);

  Future<void> clearQueue();

  /// Marks [item] as played. In the player, it leaves as at its end: the
  /// next queued one takes its place, or the player empties.
  Future<void> markPlayed(PodcastEpisode item);

  /// Moves the item at [from] so it ends up at index [to].
  Future<void> moveInQueue(int from, int to);

  Future<void> pause();

  Future<void> play();

  /// Loads [item] and starts playing it. The episode it replaces, unless
  /// finished, goes first in the queue; [item] leaves the queue.
  Future<void> playEpisode(PodcastEpisode item);

  /// Plays the queued episode at [index] now; the episode it replaces goes
  /// first in the queue (unless it was finished), to resume after.
  Future<void> playFromQueue(int index);

  /// Puts the episode first in the queue; with nothing in the player,
  /// plays it instead.
  Future<void> playNext(PodcastEpisode item);

  Future<void> removeFromQueue(int index);

  /// [remote], a Cast speaker, plays in place of the phone: it gets each start
  /// of an episode, and the volume keys and panel. Null: back to the phone.
  void routeTo(RemotePlayer? remote);

  Future<void> seek(Duration position);

  /// Seeks relative to the current position, clamped to the episode.
  Future<void> seekBy(Duration offset);

  /// The gain boost, kept for the podcast playing.
  Future<void> setBoost(BoostLevel boost);

  /// Pauses after [duration] of listening.
  void setSleepTimer(Duration duration);

  /// Pauses when the current episode ends (and doesn't start the next).
  void setSleepTimerToEndOfEpisode();

  /// Plays the first queued episode now.
  Future<void> skipToNext();

  Future<void> stop();
}

/// A Cast speaker that plays in place of the phone.
abstract interface class RemotePlayer implements RemoteVolume {
  /// Plays [item], which is in the player of the phone, paused. Its position
  /// is the one of the listening history.
  Future<void> playEpisode(PodcastEpisode item);

  /// The episode on the speaker is played, and [next] takes its place: it
  /// plays if the one before played, paused if not. Null: nothing is next.
  Future<void> replaceWith(PodcastEpisode? next);
}

/// A volume that isn't the phone's: a Cast speaker's, from 0 to 1.
abstract interface class RemoteVolume implements Listenable {
  /// Null while unknown.
  double? get volume;
  Future<void> setVolume(double volume);
}

enum PlayerPhase { idle, loading, ready, completed }

/// Player state that changes on events, not on every position tick.
@immutable
class PlaybackStatus {
  const PlaybackStatus({
    this.bufferedPosition = Duration.zero,
    this.duration,
    this.error,
    this.phase = PlayerPhase.idle,
    this.playing = false,
    this.seeking = false,
    this.speed = PlaybackSpeed.normal,
  });

  final Duration bufferedPosition;
  final Duration? duration;

  /// Set when the current episode could not be played.
  final PlaybackFailure? error;

  final PlayerPhase phase;
  final bool playing;

  /// The player buffers because of a seek in the loaded episode.
  final bool seeking;

  final PlaybackSpeed speed;

  @override
  int get hashCode => Object.hash(
    playing,
    phase,
    duration,
    bufferedPosition,
    seeking,
    speed,
    error,
  );

  /// Not during a seek: the play button stays, and it still works.
  bool get isLoading => phase == PlayerPhase.loading && !seeking;

  PlaybackStatus copyWith({
    Duration? bufferedPosition,
    bool clearError = false,
    Duration? duration,
    PlaybackFailure? error,
    PlayerPhase? phase,
    bool? playing,
    bool? seeking,
    PlaybackSpeed? speed,
  }) => PlaybackStatus(
    bufferedPosition: bufferedPosition ?? this.bufferedPosition,
    duration: duration ?? this.duration,
    error: clearError ? null : error ?? this.error,
    phase: phase ?? this.phase,
    playing: playing ?? this.playing,
    seeking: seeking ?? this.seeking,
    speed: speed ?? this.speed,
  );

  @override
  bool operator ==(Object other) =>
      other is PlaybackStatus &&
      other.playing == playing &&
      other.phase == phase &&
      other.duration == duration &&
      other.bufferedPosition == bufferedPosition &&
      other.seeking == seeking &&
      other.speed == speed &&
      other.error == error;
}
