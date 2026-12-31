/// A Cast speaker that records calls instead of playing.
library;

import 'dart:async';

import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:shared_result/result.dart';

/// A Cast SDK stand-in that records calls, with one speaker on the network.
class FakeCaster extends Caster {
  FakeCaster({this.speakers = const [CastTarget(id: SpeakerId('k'), name: 'Kitchen')]});

  /// Makes the next [cast] fail, like an unreachable speaker.
  bool failNextCast = false;

  final calls = <String>[];
  bool _connecting = false;
  bool _discovering = false;
  bool _playing = false;
  Duration _position = Duration.zero;
  double? _volume = 0.5;
  int _loads = 0;

  /// When set, [startDiscovery] ends with it.
  Completer<void>? discoveryStart;

  /// When set, the load of [cast] ends with it.
  Completer<void>? loading;

  final List<CastTarget> speakers;
  CastTarget? _castingTo;
  PodcastEpisode? _item;

  @override
  CastTarget? get castingTo {
    return _castingTo;
  }

  @override
  Duration? get duration {
    return const Duration(minutes: 42);
  }

  @override
  bool get isConnecting {
    return _connecting;
  }

  @override
  bool get isPlaying {
    return _playing;
  }

  @override
  PodcastEpisode? get item {
    return _castingTo == null ? null : _item;
  }

  @override
  Duration get position {
    return _position;
  }

  @override
  List<CastTarget> get targets {
    return _discovering ? speakers : const [];
  }

  @override
  double? get volume {
    return _volume;
  }

  /// The speaker moves on by itself, as while playing.
  void advanceTo(
    Duration position, {
    bool? playing,
  }) {
    _position = position;
    if (playing != null) _playing = playing;
    notifyListeners();
  }

  @override
  Future<Result<void, EpisodeNotCast>> cast(
    CastTarget target,
    PodcastEpisode item,
    Duration from,
  ) async {
    calls.add('cast ${target.name} ${from.inSeconds}');
    if (failNextCast) {
      failNextCast = false;
      return const Err(EpisodeNotCast('speaker unreachable'));
    }
    _loads++;
    final load = _loads;
    _item = null;
    if (loading case final loading?) {
      _connecting = true;
      notifyListeners();
      await loading.future;
      _connecting = false;
    }
    if (load != _loads) return const Err(EpisodeNotCast.cancelled());
    _castingTo = target;
    _item = item;
    _playing = false;
    _position = from;
    notifyListeners();
    return const Ok(null);
  }

  /// The episode on the speaker plays to its end.
  void finish() {
    final ended = _item;
    _playing = false;
    _item = null;
    notifyListeners();
    if (ended != null) reportFinished(ended);
  }

  /// The cast ends from the speaker, or from another phone.
  void leave() {
    _castingTo = null;
    notifyListeners();
  }

  @override
  Future<void> pause() async {
    calls.add('pause');
    _playing = false;
    notifyListeners();
  }

  @override
  Future<void> play() async {
    calls.add('play');
    _playing = true;
    notifyListeners();
  }

  @override
  Future<void> seekTo(Duration position) async {
    calls.add('seekTo ${position.inSeconds}');
    _position = position;
    notifyListeners();
  }

  @override
  Future<void> setVolume(double volume) async {
    calls.add('setVolume $volume');
    _volume = volume;
    notifyListeners();
  }

  @override
  Future<void> startDiscovery() async {
    calls.add('startDiscovery');
    await discoveryStart?.future;
    _discovering = true;
    notifyListeners();
  }

  @override
  Future<void> stopCasting() async {
    calls.add('stopCasting');
    _loads++;
    _castingTo = null;
    _item = null;
    _playing = false;
    notifyListeners();
  }

  @override
  Future<void> stopDiscovery() async {
    calls.add('stopDiscovery');
    _discovering = false;
    notifyListeners();
  }
}
