/// The sleep timer, on the phone and on the Cast speaker: see [SleepTimer].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'episode_player.dart';

/// A running sleep timer.
@immutable
sealed class SleepTimerState {
  const SleepTimerState({required this.endOfEpisode});

  /// Set to the end of the episode: a seek or a change of speed moves it.
  final bool endOfEpisode;

  /// Listening time left before the pause.
  Duration leftAt(DateTime now);
}

/// The episode plays: the pause comes at [endsAt].
final class SleepCounting extends SleepTimerState {
  const SleepCounting({required super.endOfEpisode, required this.endsAt});

  final DateTime endsAt;

  @override
  int get hashCode => Object.hash(endOfEpisode, endsAt);

  @override
  Duration leftAt(DateTime now) => endsAt.difference(now);

  @override
  bool operator ==(Object other) =>
      other is SleepCounting &&
      other.endOfEpisode == endOfEpisode &&
      other.endsAt == endsAt;
}

/// The episode is in pause, or it loads: the time left waits too.
final class SleepFrozen extends SleepTimerState {
  const SleepFrozen({required super.endOfEpisode, required this.left});

  final Duration left;

  @override
  int get hashCode => Object.hash(endOfEpisode, left);

  @override
  Duration leftAt(DateTime now) => left;

  @override
  bool operator ==(Object other) =>
      other is SleepFrozen &&
      other.endOfEpisode == endOfEpisode &&
      other.left == left;
}

/// Pauses the playback at one time, `endsAt`. It knows nothing of the queue: an
/// episode that starts just before this time plays until then.
class SleepTimer extends ValueNotifier<SleepTimerState?> {
  SleepTimer({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(null);

  Listenable? _changes;
  final DateTime Function() _clock;
  Timer? _end;
  EpisodePlayer? _player;

  /// Null when the timer is off.
  Duration? get timeLeft => value?.leftAt(_clock());

  /// Only the time that the user listens counts.
  bool get _listens {
    final state = _player?.state;
    return state != null && state.isPlaying && !state.isLoading;
  }

  void cancel() {
    _end?.cancel();
    value = null;
  }

  @override
  void dispose() {
    _end?.cancel();
    _changes?.removeListener(_onChange);
    super.dispose();
  }

  /// Call it before a seek or a change of speed, with the listening time left
  /// after it. A seek past the end moves nothing.
  void episodeEndsIn(Duration left) {
    final endOfEpisode = value?.endOfEpisode ?? false;
    if (!endOfEpisode || left <= Duration.zero) return;
    _set(left, endOfEpisode: true);
  }

  /// Counts the listening time of [player], wherever it plays.
  void follow(EpisodePlayer player) {
    _player = player;
    _changes = player.changes..addListener(_onChange);
  }

  /// Pauses after [duration] of listening.
  void start(Duration duration) => _set(duration, endOfEpisode: false);

  /// Pauses when the current episode ends. Nothing while its length is not
  /// known.
  void startEndOfEpisode() {
    final left = _player?.listeningTimeLeft;
    if (left == null) return;
    _set(left, endOfEpisode: true);
  }

  void _onChange() {
    final timer = value;
    if (timer == null || _listens == timer is SleepCounting) return;
    _set(timer.leftAt(_clock()), endOfEpisode: timer.endOfEpisode);
  }

  Future<void> _pause() async {
    cancel();
    await _player?.pause();
  }

  void _set(Duration left, {required bool endOfEpisode}) {
    _end?.cancel();
    if (!_listens) {
      value = SleepFrozen(endOfEpisode: endOfEpisode, left: left);
      return;
    }
    _end = Timer(left, _pause);
    value = SleepCounting(
      endOfEpisode: endOfEpisode,
      endsAt: _clock().add(left),
    );
  }
}
