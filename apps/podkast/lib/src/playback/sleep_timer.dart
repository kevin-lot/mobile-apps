/// The sleep timer, on the phone and on the Cast speaker: see [SleepTimer].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'episode_player.dart';

/// What stops the playback.
sealed class SleepTimerState {
  const SleepTimerState();
}

/// The end of the first episode that ends.
final class SleepAtEndOfEpisode extends SleepTimerState {
  const SleepAtEndOfEpisode();
}

/// An hourglass, with [left] in it.
@immutable
final class SleepCountdown extends SleepTimerState {
  const SleepCountdown(this.left);

  final Duration left;

  @override
  int get hashCode {
    return left.hashCode;
  }

  @override
  bool operator ==(Object other) {
    return other is SleepCountdown && other.left == left;
  }
}

/// Stops the playback after a time, or at the end of an episode. Then no
/// episode follows another one, until the user plays again.
class SleepTimer extends ValueNotifier<SleepTimerState?> {
  SleepTimer() : super(null);

  static const _second = Duration(seconds: 1);

  bool _isStopped = false;
  EpisodePlayer? _player;
  Timer? _timer;

  /// It stopped the playback, and the user did not play since.
  bool get isStopped {
    return _isStopped;
  }

  void cancel() {
    _timer?.cancel();
    value = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Pauses [player], wherever it plays.
  void follow(EpisodePlayer player) {
    _player = player;
  }

  /// The user starts the playback.
  void release() {
    _isStopped = false;
  }

  void start(Duration duration) {
    cancel();
    value = SleepCountdown(duration);
    _timer = Timer.periodic(
      _second,
      (timer) {
        // `tick` also counts the seconds that came late.
        final left = duration - _second * timer.tick;
        if (left <= Duration.zero) {
          unawaited(_stop());
          return;
        }
        value = SleepCountdown(left);
      },
    );
  }

  void startEndOfEpisode() {
    cancel();
    value = const SleepAtEndOfEpisode();
  }

  /// Asked at the end of an episode: whether the next one waits.
  bool stopsAtEnd() {
    if (value is SleepAtEndOfEpisode) {
      cancel();
      _isStopped = true;
    }
    return _isStopped;
  }

  Future<void> _stop() async {
    cancel();
    _isStopped = true;
    await _player?.pause();
  }
}
