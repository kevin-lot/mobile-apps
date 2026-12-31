/// What the system shows of the episode playing.
library;

import 'dart:io';

import 'package:audio_service/audio_service.dart';

import '../models/podcast_episode.dart';

/// The metadata shown on the lock screen and in the media notification. An
/// image of the podcasts folder has no address here: only the app can open it.
MediaItem mediaItemFor(PodcastEpisode nowPlaying) {
  final PodcastEpisode(:artworkUrl, :episode, :podcast) = nowPlaying;

  return MediaItem(
    album: podcast.title,
    artist: podcast.author ?? podcast.title,
    artUri: switch (artworkUrl) {
      final artwork? when !artwork.isInFolder => artwork.value,
      _ => null,
    },
    duration: episode.duration,
    extras: {'guid': episode.guid.value},
    id: episode.audioUrl.toString(),
    title: episode.title,
  );
}

/// [item] with its image in [file], which `audio_service` opens.
MediaItem withArtworkFile(
  MediaItem item,
  File file,
) {
  return item.copyWith(extras: {...?item.extras, 'artCacheFile': file.path});
}
