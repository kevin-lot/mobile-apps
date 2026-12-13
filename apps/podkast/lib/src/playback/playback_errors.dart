/// The player's errors, shown in the player: see [PlaybackErrors].
library;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/podcast_episode.dart';

/// Shows the player's errors ([fail]) and stops trying to play.
mixin PlaybackErrors on BaseAudioHandler {
  /// The episode in the player, if any.
  @protected
  PodcastEpisode? get inPlayer;

  /// Shows [message] as the player's error and stops trying to play.
  @protected
  void fail(String message);

  /// Since just_audio 0.10, an error stops the native player, which still says
  /// "playing". It shows, and Play loads the episode again.
  @protected
  void onPlaybackError(PlayerException error) {
    if (inPlayer == null) return;
    fail('Playback stopped: ${error.message ?? 'error ${error.code}'}');
  }

  /// A load error, or an error of the player's event stream.
  @protected
  void onPlayerError(Object error, [StackTrace? _]) => fail(
    error is PlayerException
        ? error.message ?? 'Playback failed'
        : 'Playback failed',
  );
}
