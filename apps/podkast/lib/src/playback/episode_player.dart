/// The episode that plays, on the phone or on the Cast speaker: see
/// [EpisodePlayer].
library;

import 'package:flutter/foundation.dart';

import '../cast/caster.dart';
import 'playback.dart';
import 'sleep_timer.dart';

/// What the players show of the episode, wherever it plays.
extension type const PlayState._(
  ({
    Duration? buffered,
    Duration? duration,
    bool isLoading,
    bool isPlaying,
    Duration position,
  })
  _value,
) {
  const PlayState({
    required Duration? buffered,
    required Duration? duration,
    required bool isLoading,
    required bool isPlaying,
    required Duration position,
  }) : this._((
         buffered: buffered,
         duration: duration,
         isLoading: isLoading,
         isPlaying: isPlaying,
         position: position,
       ));

  /// Null on a speaker, which does not tell it.
  Duration? get buffered => _value.buffered;

  /// Null while unknown.
  Duration? get duration => _value.duration;

  bool get isLoading => _value.isLoading;

  bool get isPlaying => _value.isPlaying;

  /// The played share, 0 to 1. 0 while the length is not known.
  double get playedFraction {
    final total = duration?.inMilliseconds ?? 0;
    if (total == 0) return 0;
    return (position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  Duration get position => _value.position;
}

/// Shows and controls the episode wherever it plays. Only this chooses between
/// the phone and the Cast speaker. `CastSync` has the queue and the volume.
class EpisodePlayer {
  const EpisodePlayer({
    required this._caster,
    required this._playback,
    required this._sleepTimer,
  });

  final Caster _caster;
  final Playback _playback;
  final SleepTimer _sleepTimer;

  /// Notifies when [state] can be different.
  Listenable get changes =>
      Listenable.merge([_caster, _playback.position, _playback.status]);

  /// Listening time left in the episode, at the current speed. Null while the
  /// length is not known. The speaker always plays at the normal speed.
  Duration? get listeningTimeLeft {
    final PlayState(:duration, :position) = state;
    if (duration == null) return null;
    final left = duration - position;
    if (left <= Duration.zero) return Duration.zero;
    if (_caster.isCasting) return left;
    return _playback.status.value.speed.listeningTime(left);
  }

  PlayState get state {
    final casting = _caster.isCasting;
    final phone = _playback.status.value;
    return PlayState(
      buffered: casting ? null : phone.bufferedPosition,
      duration: casting ? _caster.duration : phone.duration,
      isLoading: _onSpeaker ? _caster.isConnecting : phone.isLoading,
      isPlaying: _onSpeaker ? _caster.isPlaying : phone.playing,
      position: casting ? _caster.position : _playback.position.value,
    );
  }

  /// Play and pause go to the speaker as soon as it connects. The position
  /// stays the one of the phone until the speaker has the episode.
  bool get _onSpeaker => _caster.isCasting || _caster.isConnecting;

  Future<void> pause() =>
      _caster.isCasting ? _caster.pause() : _playback.pause();

  Future<void> seek(Duration position) {
    if (!_caster.isCasting) return _playback.seek(position);
    _moveSleepTimer(position);
    return _caster.seekTo(position);
  }

  /// Seeks relative to the current position, clamped to the episode.
  Future<void> seekBy(Duration offset) {
    if (!_caster.isCasting) return _playback.seekBy(offset);
    _moveSleepTimer(_caster.position + offset);
    return _caster.seekBy(offset);
  }

  /// Plays or pauses. Nothing while the phone or the speaker loads the episode.
  Future<void> toggle() async {
    final PlayState(:isLoading, :isPlaying) = state;
    if (isLoading) return;
    if (_onSpeaker) return isPlaying ? _caster.pause() : _caster.play();
    if (isPlaying) return _playback.pause();
    await _playback.play();
  }

  /// Before a seek of the speaker to [position]. The player of the phone does
  /// it for its own seeks: they also come from the notification.
  void _moveSleepTimer(Duration position) {
    final duration = _caster.duration;
    if (duration != null) _sleepTimer.episodeEndsIn(duration - position);
  }
}
