import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../models/podcast_episode.dart';
import '../playback/playback.dart';

/// The identifier that Google Cast gives to a speaker.
extension type const SpeakerId(String value) implements Object {}

/// Sends the current episode to a Cast speaker and controls it there. The
/// speaker fetches the audio, so files on the phone cannot be cast.
abstract class Caster extends ChangeNotifier implements RemoteVolume {
  final _finished = StreamController<PodcastEpisode>.broadcast();

  /// The speaker playing, if casting.
  CastTarget? get castingTo;

  Duration? get duration;

  /// Connecting to a speaker and loading the episode there.
  bool get isConnecting;

  bool get isPlaying;

  /// The episode on the speaker, while casting.
  PodcastEpisode? get item;

  Duration get position;

  /// Speakers found on the network while [startDiscovery] runs.
  List<CastTarget> get targets;

  /// The speaker's volume, from 0 to 1; null when unknown.
  @override
  double? get volume;

  /// Each episode that played to its end on the speaker.
  Stream<PodcastEpisode> get finished {
    return _finished.stream;
  }

  bool get isCasting {
    return castingTo != null;
  }

  /// Loads [item] at [from], in pause. A stop of the cast, or another episode,
  /// during the load ends it with [EpisodeNotCast.cancelled].
  Future<Result<void, EpisodeNotCast>> cast(
    CastTarget target,
    PodcastEpisode item,
    Duration from,
  );

  Future<void> pause();

  Future<void> play();

  Future<void> seekTo(Duration position);

  @override
  Future<void> setVolume(double volume);

  Future<void> startDiscovery();

  /// Ends casting. `CastSync` gives the position to the phone.
  Future<void> stopCasting();

  Future<void> stopDiscovery();

  @override
  void dispose() {
    unawaited(_finished.close());
    super.dispose();
  }

  Future<void> seekBy(Duration offset) {
    var target = position + offset;
    if (target < Duration.zero) target = Duration.zero;
    final total = duration;
    if (total != null && target > total) target = total;
    return seekTo(target);
  }

  /// For implementations: [item] ended on the speaker.
  @protected
  void reportFinished(PodcastEpisode item) {
    _finished.add(item);
  }
}

/// The app does not reach the speaker, or the speaker does not take the episode.
final class EpisodeNotCast implements Failure {
  const EpisodeNotCast(this.cause) : isCancelled = false;

  /// The user asked for something else during the load.
  const EpisodeNotCast.cancelled() : cause = 'Cancelled', isCancelled = true;

  final String cause;
  final bool isCancelled;

  @override
  String get message {
    return 'Not cast: $cause';
  }

  @override
  String toString() {
    return message;
  }
}

/// A speaker (or TV) that can play an episode: Google Cast devices.
@immutable
class CastTarget {
  const CastTarget({
    required this.id,
    required this.name,
    this.model,
  });

  final SpeakerId id;
  final String? model;
  final String name;

  @override
  int get hashCode {
    return id.hashCode;
  }

  @override
  bool operator ==(Object other) {
    return other is CastTarget && other.id == id;
  }
}

/// No speaker and no casting, for the tests.
class NoCaster extends Caster {
  @override
  CastTarget? get castingTo {
    return null;
  }

  @override
  Duration? get duration {
    return null;
  }

  @override
  bool get isConnecting {
    return false;
  }

  @override
  bool get isPlaying {
    return false;
  }

  @override
  PodcastEpisode? get item {
    return null;
  }

  @override
  Duration get position {
    return Duration.zero;
  }

  @override
  List<CastTarget> get targets {
    return const [];
  }

  @override
  double? get volume {
    return null;
  }

  @override
  Future<Result<void, EpisodeNotCast>> cast(
    CastTarget target,
    PodcastEpisode item,
    Duration from,
  ) async {
    return const Ok(null);
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> play() async {}

  @override
  Future<void> seekTo(Duration position) async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> startDiscovery() async {}

  @override
  Future<void> stopCasting() async {}

  @override
  Future<void> stopDiscovery() async {}
}

/// Whether [item] can be cast: online episodes only.
bool canCast(PodcastEpisode item) {
  return !item.episode.audioUrl.isFile;
}

/// Whether a speaker has the media [asked]. For a moment, it still reports the
/// one [before]. It can give its own name to the new one.
bool hasLoaded(
  String? reported, {
  required String asked,
  String? before,
}) {
  return reported != null && (reported == asked || reported != before);
}
