/// The sleep timer, on the phone and on the Cast speaker: see [SleepTimer].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'episode_player.dart';

/// Stops the playback after some listening time, or at the end of the episode.
/// Before what comes after an episode, the players ask [stopsAtEnd].
class SleepTimer extends ValueNotifier<SleepTimerState?> {
  SleepTimer({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(null);

  /// Until then, the listening time is counted.
  late DateTime _countedUntil;

  /// The time is out, and the player is not in pause yet.
  bool _pausing = false;

  final DateTime Function() _clock;
  EpisodePlayer? _player;
  Timer? _ticker;

  void cancel() {
    _ticker?.cancel();
    _ticker = null;
    value = null;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Counts the listening time of [player], wherever it plays.
  void follow(EpisodePlayer player) => _player = player;

  /// Pauses after [duration] of listening.
  void start(Duration duration) => _run(SleepTimerState(remaining: duration));

  /// Stops when the current episode ends. The next one does not start.
  void startEndOfEpisode() => _run(
    SleepTimerState(
      endOfEpisode: true,
      remaining: _player?.listeningTimeLeft ?? Duration.zero,
    ),
  );

  /// At the end of an episode: whether nothing plays after it. The timer is
  /// then off. The next tick would come during a load, which does not count.
  bool stopsAtEnd() {
    final timer = value;
    if (timer == null) return _pausing;
    final remaining = timer.remaining - _takeElapsed();
    if (timer.endOfEpisode || remaining <= Duration.zero) {
      cancel();
      return true;
    }
    value = SleepTimerState(remaining: remaining);
    return false;
  }

  /// Advances by [elapsed] wall time. A pause and a load do not count: a load
  /// would start the episode after the pause of the timer.
  @visibleForTesting
  Future<void> tick(Duration elapsed) async {
    final player = _player;
    final timer = value;
    if (player == null || timer == null) return;
    final PlayState(:isLoading, :isPlaying) = player.state;
    if (isLoading || !isPlaying) return;
    if (timer.endOfEpisode) {
      // Only what the user sees: the end itself stops the playback.
      final left = player.listeningTimeLeft ?? timer.remaining;
      value = SleepTimerState(endOfEpisode: true, remaining: left);
      return;
    }
    final remaining = timer.remaining - elapsed;
    if (remaining > Duration.zero) {
      value = SleepTimerState(remaining: remaining);
      return;
    }
    cancel();
    _pausing = true;
    try {
      await player.pause();
    } finally {
      _pausing = false;
    }
  }

  void _run(SleepTimerState timer) {
    _countedUntil = _clock();
    value = timer;
    _ticker?.cancel();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(tick(_takeElapsed())),
    );
  }

  /// The time since the last count, which now counts until here.
  Duration _takeElapsed() {
    final now = _clock();
    final elapsed = now.difference(_countedUntil);
    _countedUntil = now;
    return elapsed;
  }
}

/// A running sleep timer.
@immutable
class SleepTimerState {
  const SleepTimerState({required this.remaining, this.endOfEpisode = false});

  /// Stops when the current episode ends, instead of after a set time.
  final bool endOfEpisode;

  /// Listening time left before the stop.
  final Duration remaining;

  @override
  int get hashCode => Object.hash(remaining, endOfEpisode);

  @override
  bool operator ==(Object other) =>
      other is SleepTimerState &&
      other.remaining == remaining &&
      other.endOfEpisode == endOfEpisode;
}
