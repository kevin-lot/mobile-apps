/// Keeps the app in step with the episode on a Cast speaker: see
/// [CastSync].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../models/podcast_episode.dart';
import '../playback/playback.dart';
import 'caster.dart';

/// While casting, the speaker plays: this saves progress, routes the volume
/// and chains the queue there (design/podkast/feature/cast.md).
class CastSync {
  CastSync({
    required this._caster,
    required this._playback,
    this.saveEvery = const Duration(seconds: 5),
  });

  bool _wasPlaying = false;

  final Duration saveEvery;
  final Caster _caster;
  StreamSubscription<PodcastEpisode>? _finished;
  final Playback _playback;
  Duration? _saved;

  void dispose() {
    _caster.removeListener(_onChange);
    unawaited(_finished?.cancel());
  }

  void start() {
    _caster.addListener(_onChange);
    _finished = _caster.finished.listen(_onFinished);
  }

  void _onChange() {
    _playback.routeVolumeTo(_caster.isCasting ? _caster : null);
    final item = _caster.item;
    final playing = _caster.isPlaying;
    if (item == null) {
      _saved = null;
      _wasPlaying = false;
      return;
    }
    final position = _caster.position;
    final paused = _wasPlaying && !playing;
    _wasPlaying = playing;
    final saved = _saved;
    if (!paused && saved != null && (position - saved).abs() < saveEvery) {
      return;
    }
    _saved = position;
    unawaited(
      _playback.history.record(
        item,
        duration: _caster.duration,
        position: position,
      ),
    );
  }

  Future<void> _onFinished(PodcastEpisode ended) async {
    final target = _caster.castingTo;
    // Out of the phone's player too: the next one takes its place there.
    await _playback.markPlayed(ended);
    final next = _playback.nowPlaying.value;
    if (target == null || next == null || !canCast(next)) {
      await _caster.stopCasting();
      return;
    }
    final from =
        _playback.history.progressOf(next)?.resumePosition ?? Duration.zero;
    if (await _caster.cast(target, next, from) case Err(:final failure)) {
      debugPrint('Cast of the next episode failed: $failure');
      await _caster.stopCasting();
    }
  }
}
