/// Keeps the app in step with the episode on a Cast speaker: see
/// [CastSync].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../models/podcast_episode.dart';
import '../playback/playback.dart';
import '../playback/sleep_timer.dart';
import 'caster.dart';

/// While casting, the speaker plays: this saves progress, and routes there the
/// volume, each start and the queue (design/podkast/feature/cast.md).
class CastSync implements RemotePlayer {
  CastSync({
    required this._caster,
    required this._playback,
    required this._sleepTimer,
    this.saveEvery = const Duration(seconds: 5),
  });

  /// Less is the phone that settles after its pause, not a seek.
  static const _leastSeek = Duration(seconds: 1);

  bool _wasCasting = false;
  bool _wasPlaying = false;

  final Duration saveEvery;
  final Caster _caster;
  StreamSubscription<PodcastEpisode>? _finished;

  /// The episode on the speaker at the last change.
  PodcastEpisode? _last;

  /// The position of the phone when the speaker began to connect.
  Duration? _phoneFrom;

  final Playback _playback;
  Duration? _saved;
  final SleepTimer _sleepTimer;

  /// The episode that the speaker loads, until it has it.
  PodcastEpisode? _starting;

  @override
  double? get volume {
    return _caster.volume;
  }

  @override
  void addListener(VoidCallback listener) {
    _caster.addListener(listener);
  }

  void dispose() {
    _caster.removeListener(_onChange);
    unawaited(_finished?.cancel());
  }

  /// Plays [item] on the speaker. The phone plays what the speaker cannot: a
  /// file on the phone, or an episode that it refuses.
  @override
  Future<void> playEpisode(PodcastEpisode item) async {
    if (_starting == item) return;
    if (_caster.item == item) return _caster.play();
    // Its last seconds: the speaker leaves it now.
    if (_caster.item case final left?) _save(left);
    if (await _castOn(_caster.castingTo, item)) return _playLoaded(item);
    // The sleep timer came during the load.
    if (_sleepTimer.isStopped) return;
    // Already the case, unless the speaker left without a word.
    _playback.routeTo(null);
    await _playback.play();
  }

  @override
  void removeListener(VoidCallback listener) {
    _caster.removeListener(listener);
  }

  /// See [RemotePlayer.replaceWith]. An episode that ended counts as played to
  /// its end: the next one plays.
  @override
  Future<void> replaceWith(PodcastEpisode? next) async {
    if (next == null) return _caster.stopCasting();
    final paused = _caster.item != null && !_caster.isPlaying;
    if (await _castOn(_caster.castingTo, next) && !paused) {
      await _playLoaded(next);
    }
  }

  @override
  Future<void> setVolume(double volume) {
    return _caster.setVolume(volume);
  }

  void start() {
    _caster.addListener(_onChange);
    _finished = _caster.finished.listen((ended) => unawaited(_end(ended)));
  }

  /// Loads [item] on [target], from where the user was. If not possible, the
  /// cast ends, and the answer is false.
  Future<bool> _castOn(
    CastTarget? target,
    PodcastEpisode item,
  ) async {
    if (target == null || !canCast(item)) {
      await _caster.stopCasting();
      return false;
    }
    final from = _playback.history.progressOf(item)?.resumePosition ?? Duration.zero;
    _starting = item;
    final result = await _caster.cast(target, item, from);
    if (_starting == item) _starting = null;
    if (result case Err(:final failure)) {
      // By the user: nothing is left to do.
      if (failure.isCancelled) return true;
      debugPrint('Cast of another episode failed: $failure');
      await _caster.stopCasting();
      return false;
    }
    return true;
  }

  /// [ended] leaves the player of the phone too: the next one takes its place
  /// there, then on the speaker. After a stop of the sleep timer, it waits.
  Future<void> _end(PodcastEpisode ended) {
    _sleepTimer.stopsAtEnd();
    return _playback.markPlayed(ended);
  }

  /// The cast ended, from the app, the speaker or another phone: the phone
  /// has the position of the speaker, paused.
  void _handBack() {
    final last = _last;
    if (last == null || _playback.nowPlaying.value != last) return;
    // The player of the phone saves nothing while it loads.
    _save(last);
    unawaited(_playback.seek(_caster.position));
  }

  void _onChange() {
    if (!_caster.isCasting) {
      _phoneFrom = _caster.isConnecting ? _phoneFrom ?? _playback.position.value : null;
    }
    final starts = _caster.isCasting && !_wasCasting;
    _wasCasting = _caster.isCasting;
    _playback.routeTo(_wasCasting ? this : null);
    if (starts) unawaited(_takeOver());
    final item = _caster.item;
    final playing = _caster.isPlaying;
    if (!_wasCasting) {
      _starting = null;
      _handBack();
    }
    _last = item;
    if (item == null) {
      _saved = null;
      _wasPlaying = false;
      return;
    }
    // Marked as played: it leaves the speaker, with nothing to save.
    if (_playback.nowPlaying.value != item) return;
    final position = _caster.position;
    final paused = _wasPlaying && !playing;
    _wasPlaying = playing;
    final saved = _saved;
    if (!paused && saved != null && (position - saved).abs() < saveEvery) {
      return;
    }
    _save(item);
  }

  /// Not when the sleep timer stopped the playback during the load, nor over
  /// another episode, that the user started.
  Future<void> _playLoaded(PodcastEpisode item) async {
    if (_sleepTimer.isStopped || _caster.item != item) return;
    await _caster.play();
  }

  /// Saves the position of the speaker, which has [item].
  void _save(PodcastEpisode item) {
    final position = _saved = _caster.position;
    unawaited(
      _playback.history.record(
        item,
        duration: _caster.duration,
        position: position,
      ),
    );
  }

  /// The user can seek, or start an episode, on the phone while the speaker
  /// connects: it goes on there.
  Future<void> _takeOver() async {
    final from = _phoneFrom;
    final to = _playback.position.value;
    final playing = _playback.status.value.playing;
    _phoneFrom = null;
    // First: the phone and the speaker never play at the same time.
    if (playing) await _playback.pause();
    if (from != null && _playback.nowPlaying.value == _caster.item && (to - from).abs() >= _leastSeek) {
      await _caster.seekTo(to);
    }
    if (!playing) return;
    if (_playback.nowPlaying.value case final current?) {
      await playEpisode(current);
    }
  }
}
