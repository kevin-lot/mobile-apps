/// What the system shows of the episode playing.
library;

import 'package:audio_service/audio_service.dart';

import '../models/podcast_episode.dart';

/// Whether [artwork] is in the podcasts folder, closed to the other apps.
bool isOfFolder(Uri? artwork) => artwork?.isScheme('content') ?? false;

/// The metadata shown on the lock screen and in the media notification. An
/// image of the podcasts folder has no address here: only the app can open it.
MediaItem mediaItemFor(PodcastEpisode nowPlaying) {
  final PodcastEpisode(:artworkUrl, :episode, :podcast) = nowPlaying;

  return MediaItem(
    album: podcast.title,
    artUri: isOfFolder(artworkUrl) ? null : artworkUrl,
    artist: podcast.author ?? podcast.title,
    duration: episode.duration,
    extras: {'guid': episode.guid},
    id: episode.audioUrl.toString(),
    title: episode.title,
  );
}

/// [item] with its image in the file [path], which `audio_service` opens.
MediaItem withArtworkFile(MediaItem item, String path) =>
    item.copyWith(extras: {...?item.extras, 'artCacheFile': path});
