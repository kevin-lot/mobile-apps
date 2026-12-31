import 'package:shared_result/result.dart';

import 'addresses.dart';
import 'ids.dart';
import 'stored_copy.dart';

/// The last second that a [DateTime] can have.
const _lastSecond = 8640000000000;

/// A podcast directory a search result came from.
enum DirectorySource {
  apple('Apple'),
  podcastIndex('Podcast Index');

  const DirectorySource(this.label);

  final String label;
}

/// A podcast show, as returned by a directory or read from its RSS feed.
class Podcast {
  const Podcast({
    required this.feedUrl,
    required this.title,
    this.artworkUrl,
    this.author,
    this.description,
    this.episodeCount,
    this.foundBy = const {},
    this.id,
    this.itunesId,
    this.lastEpisodeAt,
    this.link,
  });

  final ArtworkUrl? artworkUrl;
  final String? author;
  final String? description;

  /// From a directory, not stored. It tells search results apart: a show often
  /// has several feeds.
  final int? episodeCount;

  final FeedUrl feedUrl;

  /// The directories that found it, for search results. Not stored.
  final Set<DirectorySource> foundBy;

  /// Null when the podcast did not come from Podcast Index.
  final PodcastIndexId? id;

  /// When known, for its ratings.
  final ItunesId? itunesId;

  final DateTime? lastEpisodeAt;
  final Uri? link;
  final String title;

  @override
  int get hashCode {
    return feedUrl.hashCode;
  }

  /// From the text of [toJson].
  static Result<Podcast, UnreadableCopy> decode(String text) {
    return copyOf(text).andThen(
      (json) => switch (json) {
        {'feedUrl': final String url, 'title': final String title} => switch (FeedUrl.tryParse(url)) {
          final feedUrl? => Ok(
            Podcast(
              artworkUrl: ArtworkUrl.tryParse(_text(json['artworkUrl'])),
              author: _text(json['author']),
              description: _text(json['description']),
              feedUrl: feedUrl,
              id: PodcastIndexId.tryParse(_number(json['id'])),
              itunesId: ItunesId.tryParse(_number(json['itunesId'])),
              link: _uri(json['link']),
              title: title,
            ),
          ),
          null => const Err(UnreadableCopy('A feed with no address')),
        },
        _ => const Err(UnreadableCopy('Not a podcast')),
      },
    );
  }

  /// From a result of iTunes Search. Null without a feed URL: Apple lists
  /// some shows and does not give their feed.
  static Podcast? fromItunes(Map<String, dynamic> json) {
    final feed = _onlineFeed(json['feedUrl']);
    if (feed == null) return null;
    return Podcast(
      artworkUrl: ArtworkUrl.tryParse(_nonEmpty(json['artworkUrl600']) ?? _nonEmpty(json['artworkUrl100'])),
      author: _nonEmpty(json['artistName']),
      episodeCount: _positive(json['trackCount']),
      feedUrl: feed,
      foundBy: const {DirectorySource.apple},
      itunesId: ItunesId.tryParse(_number(json['collectionId'])),
      lastEpisodeAt: switch (json['releaseDate']) {
        final String date => DateTime.tryParse(date),
        _ => null,
      },
      title: _nonEmpty(json['collectionName']) ?? 'Untitled podcast',
    );
  }

  /// From a `feed` object of Podcast Index. Null without a feed URL.
  static Podcast? fromPodcastIndex(Map<String, dynamic> json) {
    final feed = _onlineFeed(json['url']);
    if (feed == null) return null;
    return Podcast(
      artworkUrl: ArtworkUrl.tryParse(_nonEmpty(json['artwork']) ?? _nonEmpty(json['image'])),
      author: _nonEmpty(json['author']) ?? _nonEmpty(json['ownerName']),
      description: _nonEmpty(json['description']),
      episodeCount: _positive(json['episodeCount']),
      feedUrl: feed,
      foundBy: const {DirectorySource.podcastIndex},
      id: PodcastIndexId.tryParse(_number(json['id'])),
      itunesId: ItunesId.tryParse(_number(json['itunesId'])),
      lastEpisodeAt: switch (json['newestItemPubdate']) {
        final int seconds when seconds > 0 && seconds <= _lastSecond => DateTime.fromMillisecondsSinceEpoch(
          seconds * 1000,
          isUtc: true,
        ),
        _ => null,
      },
      link: _uri(_nonEmpty(json['link'])),
      title: _nonEmpty(json['title']) ?? 'Untitled podcast',
    );
  }

  /// This podcast, also found as [other] by another directory: keeps its
  /// details, takes [other]'s Apple id when it had none.
  Podcast foundAlsoAs(Podcast other) {
    return Podcast(
      artworkUrl: artworkUrl,
      author: author,
      description: description,
      episodeCount: episodeCount ?? other.episodeCount,
      feedUrl: feedUrl,
      foundBy: {...foundBy, ...other.foundBy},
      id: id,
      itunesId: itunesId ?? other.itunesId,
      lastEpisodeAt: lastEpisodeAt ?? other.lastEpisodeAt,
      link: link,
      title: title,
    );
  }

  /// For storage (database rows).
  Map<String, Object?> toJson() {
    return {
      'title': title,
      'feedUrl': feedUrl.toString(),
      'id': ?id?.value,
      'itunesId': ?itunesId?.value,
      'author': ?author,
      'description': ?description,
      'artworkUrl': ?artworkUrl?.toString(),
      'link': ?link?.toString(),
    };
  }

  @override
  String toString() {
    return 'Podcast($title, $feedUrl)';
  }

  @override
  bool operator ==(Object other) {
    return other is Podcast && other.feedUrl == feedUrl;
  }
}

String? _nonEmpty(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

int? _number(Object? value) {
  return value is int ? value : null;
}

/// A directory lists no show of this device.
FeedUrl? _onlineFeed(Object? value) {
  return switch (FeedUrl.tryParse(_nonEmpty(value))) {
    final feed? when !feed.isFolder => feed,
    _ => null,
  };
}

int? _positive(Object? value) {
  return switch (value) {
    final int number when number > 0 => number,
    _ => null,
  };
}

String? _text(Object? value) {
  return value is String ? value : null;
}

Uri? _uri(Object? value) {
  return value is String ? Uri.tryParse(value) : null;
}
