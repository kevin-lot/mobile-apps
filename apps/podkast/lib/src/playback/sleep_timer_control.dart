/// The sleep timer, run by the player: see [SleepTimerControl].
library;

import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import 'podcast_sound.dart';
import 'sleep_timer.dart';

/// Pauses after a set listening time, or at the end of the episode: a
/// [SleepTimer] advanced every second while [timedPlayer] plays.
mixin SleepTimerControl on BaseAudioHandler {
  final _timer = SleepTimer();
  DateTime _lastSleepTick = DateTime.now();

  Timer? _sleepTicker;

  /// The episode's length, while the player doesn't know it yet.
  Duration? get knownDuration;

  /// The player the listening time is counted on.
  AudioPlayer get timedPlayer;

  /// The running sleep timer, if any (see `Playback.sleepTimer`).
  ValueListenable<SleepTimerState?> get sleepTimer => _timer;

  void cancelSleepTimer() {
    _timer.cancel();
    _sleepTicker?.cancel();
    _sleepTicker = null;
  }

  void disposeSleepTimer() {
    cancelSleepTimer();
    _timer.dispose();
  }

  void setSleepTimer(Duration duration) {
    _timer.start(duration);
    _startSleepTicker();
  }

  void setSleepTimerToEndOfEpisode() {
    _timer.startEndOfEpisode(_remainingInEpisode() ?? Duration.zero);
    _startSleepTicker();
  }

  /// Advances the sleep timer by [elapsed] wall time, counted only while
  /// playing; pauses when it runs out. Called every second by a ticker.
  @visibleForTesting
  void sleepTick(Duration elapsed) {
    if (!timedPlayer.playing) return;
    final expired = _timer.tick(
      elapsed,
      remainingInEpisode: _remainingInEpisode(),
    );
    if (!expired) return;
    cancelSleepTimer();
    unawaited(pause());
  }

  /// At the end of an episode: whether the timer ends playback there (it
  /// was set to the end of the episode). It's then off.
  bool stopsAtEndOfEpisode() {
    if (!_timer.isEndOfEpisode) return false;
    cancelSleepTimer();
    return true;
  }

  /// Listening time left in the episode, at the current speed.
  Duration? _remainingInEpisode() {
    final duration = timedPlayer.duration ?? knownDuration;
    if (duration == null) return null;
    final left = duration - timedPlayer.position;
    final speed =
        PlaybackSpeed.tryParse(timedPlayer.speed) ?? PlaybackSpeed.normal;
    return Duration(microseconds: (left.inMicroseconds / speed.value).round());
  }

  void _startSleepTicker() {
    _sleepTicker?.cancel();
    _lastSleepTick = DateTime.now();
    _sleepTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now();
      final elapsed = now.difference(_lastSleepTick);
      _lastSleepTick = now;
      sleepTick(elapsed);
    });
  }
}
