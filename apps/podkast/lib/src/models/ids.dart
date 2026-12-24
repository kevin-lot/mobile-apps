/// The identifiers of a podcast in the directories, and of an episode in its
/// feed.
library;

/// Identifier within the feed: the `<guid>`, or a computed `h1:` one (see
/// `episodeIdFor`). It is the path of the file for a show of the device.
extension type const EpisodeId._(String value) implements Object {
  factory EpisodeId(String value) =>
      tryParse(value) ??
      (throw ArgumentError.value(value, 'value', 'must not be empty'));

  static EpisodeId? tryParse(String? value) =>
      value == null || value.isEmpty ? null : EpisodeId._(value);
}

/// The identifier of a podcast in Apple Podcasts.
extension type const ItunesId._(int value) implements Object {
  factory ItunesId(int value) =>
      tryParse(value) ??
      (throw ArgumentError.value(value, 'value', 'must be positive'));

  static ItunesId? tryParse(int? value) =>
      value == null || value <= 0 ? null : ItunesId._(value);
}

/// The identifier of a feed in Podcast Index.
extension type const PodcastIndexId._(int value) implements Object {
  factory PodcastIndexId(int value) =>
      tryParse(value) ??
      (throw ArgumentError.value(value, 'value', 'must be positive'));

  static PodcastIndexId? tryParse(int? value) =>
      value == null || value <= 0 ? null : PodcastIndexId._(value);
}
