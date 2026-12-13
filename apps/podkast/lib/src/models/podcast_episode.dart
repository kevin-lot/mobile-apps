/// An episode with its podcast, and the key of an episode in the database.
library;

import 'package:flutter/foundation.dart';

import 'episode.dart';
import 'podcast.dart';

/// An episode and the podcast it is from: what plays, waits in the queue,
/// is downloaded or has a progress.
@immutable
class PodcastEpisode {
  const PodcastEpisode(this.podcast, this.episode);

  final Episode episode;
  final Podcast podcast;

  Uri? get artworkUrl => episode.imageUrl ?? podcast.artworkUrl;

  @override
  int get hashCode => Object.hash(episode, podcast);

  EpisodeKey get key => EpisodeKey(podcast.feedUrl, episode.guid);

  @override
  String toString() => 'PodcastEpisode(${podcast.title}, ${episode.title})';

  @override
  bool operator ==(Object other) =>
      other is PodcastEpisode &&
      other.episode == episode &&
      other.podcast == podcast;
}

/// The key of an episode across tables (progress, downloads, episodes): its
/// feed and its identifier in the feed. A type, so a guid is never taken for it.
extension type const EpisodeKey._(String _value) implements String {
  EpisodeKey(Uri feedUrl, String guid) : this._('$feedUrl#$guid');

  /// A key read from the database.
  const EpisodeKey.stored(String value) : this._(value);

  /// The first `#` splits the key. Feed URLs write `#` as `%23`, or put it in
  /// a fragment, which feeds do not use.
  String get feedUrl => _value.split('#').first;

  String get guid => _value.substring(_value.indexOf('#') + 1);
}
