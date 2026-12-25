/// The listening progress, saved by the player: see [ProgressTracking].
library;

import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/podcast_episode.dart';
import 'listening_history.dart';
import 'playback.dart';

/// How often the position is saved while playing.
const _saveInterval = Duration(seconds: 5);

/// Saves the position of the episode in [history]. It saves at start, every
/// 5 s while playing, on pause, seek or switch, and at the end.
mixin ProgressTracking on BaseAudioHandler {
  DateTime _lastSavedAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _completionRecorded = false;

  /// Where progress is kept.
  ListeningHistory get history;

  /// The episode in the player, if any.
  @protected
  PodcastEpisode? get inPlayer;

  /// The episode's length, while the player doesn't know it yet.
  Duration? get knownDuration;

  /// Whether a Cast speaker plays: it has the position, and `CastSync` saves it.
  bool get playsRemotely;

  /// The player state: progress is saved only while ready, without error.
  ValueListenable<PlaybackStatus> get status;

  /// The player the position is read from.
  AudioPlayer get timedPlayer;

  /// Whether the end of the episode in the player is recorded.
  @protected
  bool get completionRecorded => _completionRecorded;

  /// Nothing to save with no episode, or with one that failed, still loads or
  /// is finished. During a cast, the player of the phone is at an old position.
  Future<void> saveProgress() async {
    final current = inPlayer;
    final status = this.status.value;
    if (current == null ||
        playsRemotely ||
        status.error != null ||
        status.phase != PlayerPhase.ready) {
      return;
    }
    _lastSavedAt = DateTime.now();
    await history.record(
      current,
      duration: timedPlayer.duration ?? knownDuration,
      position: timedPlayer.position,
    );
  }

  /// The episode in the player is not at its end any more: a new episode,
  /// or a seek back after the end.
  @protected
  void clearCompletion() => _completionRecorded = false;

  /// Records the episode in the player as played to its end, once.
  @protected
  Future<void> recordCompletion() async {
    final current = inPlayer;
    if (current == null || _completionRecorded) return;
    _completionRecorded = true;
    final duration = timedPlayer.duration ?? knownDuration;
    await history.record(
      current,
      completed: true,
      duration: duration,
      position: duration ?? timedPlayer.position,
    );
  }

  /// Records [item] as started at [position]: lists fill their ring from
  /// it at once.
  @protected
  Future<void> recordStart(
    PodcastEpisode item, {
    required Duration position,
  }) async {
    _lastSavedAt = DateTime.now();
    await history.record(
      item,
      duration: timedPlayer.duration ?? item.episode.duration,
      position: position,
    );
  }

  /// Saves the position when the last save is 5 s old, while playing.
  @protected
  void saveProgressIfDue() {
    final now = DateTime.now();
    if (!timedPlayer.playing || now.difference(_lastSavedAt) < _saveInterval) {
      return;
    }
    unawaited(saveProgress());
  }
}
