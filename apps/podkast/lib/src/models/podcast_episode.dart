/// An episode with its podcast, and the key of an episode in the database.
library;

import 'package:flutter/foundation.dart';

import 'addresses.dart';
import 'episode.dart';
import 'ids.dart';
import 'podcast.dart';

/// The key of an episode across tables (progress, downloads, episodes): its
/// feed and its identifier in the feed.
extension type const EpisodeKey._(String value) implements Object {
  EpisodeKey(
    FeedUrl feedUrl,
    EpisodeId id,
  ) : this._('$feedUrl#${id.value}');

  /// A key read from the database.
  const EpisodeKey.stored(String value) : this._(value);

  /// The first `#` splits the key. Feed URLs write `#` as `%23`, or put it in
  /// a fragment, which feeds do not use.
  EpisodeId? get id {
    return EpisodeId.tryParse(value.substring(value.indexOf('#') + 1));
  }

  /// The identifier in [feedUrl]. Null for an episode of another feed.
  EpisodeId? idIn(FeedUrl feedUrl) {
    final prefix = '$feedUrl#';
    if (!value.startsWith(prefix)) return null;
    return EpisodeId.tryParse(value.substring(prefix.length));
  }

  bool isIn(FolderUrl folder) {
    return value.startsWith('$folder');
  }
}

/// An episode and the podcast it is from: what plays, waits in the queue,
/// is downloaded or has a progress.
@immutable
class PodcastEpisode {
  const PodcastEpisode(
    this.podcast,
    this.episode,
  );

  final Episode episode;
  final Podcast podcast;

  ArtworkUrl? get artworkUrl {
    return episode.imageUrl ?? podcast.artworkUrl;
  }

  @override
  int get hashCode {
    return Object.hash(episode, podcast);
  }

  EpisodeKey get key {
    return EpisodeKey(podcast.feedUrl, episode.guid);
  }

  @override
  String toString() {
    return 'PodcastEpisode(${podcast.title}, ${episode.title})';
  }

  @override
  bool operator ==(Object other) {
    return other is PodcastEpisode && other.episode == episode && other.podcast == podcast;
  }
}
