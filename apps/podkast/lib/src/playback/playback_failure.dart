/// Why the player does not play the episode.
library;

import 'package:shared_result/result.dart';

sealed class PlaybackFailure implements Failure {
  const PlaybackFailure();

  @override
  String toString() {
    return message;
  }
}

/// The episode did not load. [cause] comes from the player.
final class EpisodeNotLoaded extends PlaybackFailure {
  const EpisodeNotLoaded([this.cause]);

  final String? cause;

  @override
  String get message {
    return cause ?? 'Playback failed';
  }
}

/// An error stopped the episode that played.
final class PlaybackCut extends PlaybackFailure {
  const PlaybackCut(this.cause);

  final String cause;

  @override
  String get message {
    return 'Playback stopped: $cause';
  }
}
