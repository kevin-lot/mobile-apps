/// What the system shows of the episode playing.
library;

import 'package:audio_service/audio_service.dart';

import '../models/podcast_episode.dart';

/// The metadata shown on the lock screen and in the media notification.
MediaItem mediaItemFor(PodcastEpisode nowPlaying) {
  final PodcastEpisode(:episode, :podcast) = nowPlaying;

  return MediaItem(
    album: podcast.title,
    artUri: nowPlaying.artworkUrl,
    artist: podcast.author ?? podcast.title,
    duration: episode.duration,
    extras: {'guid': episode.guid},
    id: episode.audioUrl.toString(),
    title: episode.title,
  );
}
