/// The player's errors, shown in the player: see [PlaybackErrors].
library;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/podcast_episode.dart';
import 'playback_failure.dart';

/// Shows the player's errors ([fail]) and stops trying to play.
mixin PlaybackErrors on BaseAudioHandler {
  /// The episode in the player, if any.
  @protected
  PodcastEpisode? get inPlayer;

  /// Shows [failure] as the player's error and stops trying to play.
  @protected
  void fail(PlaybackFailure failure);

  /// Since just_audio 0.10, an error stops the native player, which still says
  /// "playing". It shows, and Play loads the episode again.
  @protected
  void onPlaybackError(PlayerException error) {
    if (inPlayer == null) return;
    fail(
      PlaybackCut(
        error.message ?? 'error ${error.code}',
      ),
    );
  }

  /// A load error, or an error of the player's event stream.
  @protected
  void onPlayerError(
    Object error, [
    StackTrace? _,
  ]) {
    fail(
      EpisodeNotLoaded(
        error is PlayerException ? error.message : null,
      ),
    );
  }
}
