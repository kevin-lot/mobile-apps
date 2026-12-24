/// Stand-ins for the network: Podcast Index, RSS feeds, chapters files,
/// Apple.
library;

import 'dart:async';
import 'dart:io';

import 'package:podkast/src/data/chapters_file.dart';
import 'package:podkast/src/data/podcast_index_client.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/models/chapter.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/ratings/apple_ratings.dart';

import 'fixtures.dart';

/// A request of a feed, with the `ETag` sent.
extension type const FeedRequest._(({String? etag, Uri url}) _value) {
  const FeedRequest({required String? etag, required Uri url})
    : this._((etag: etag, url: url));

  String? get etag => _value.etag;

  Uri get url => _value.url;
}

/// Serves [chapters] for every chapters file; records what was asked.
class FakeChaptersFetcher implements ChaptersFileFetcher {
  FakeChaptersFetcher({this.chapters = const []});

  final asked = <Uri>[];

  /// Fails like a phone offline.
  bool offline = false;

  List<Chapter> chapters;

  /// While set, each download waits for it: a slow server.
  Future<void>? slow;

  @override
  Future<List<Chapter>> fetchChapters(Uri url) async {
    asked.add(url);
    await slow;
    if (offline) throw const SocketException('offline');
    return chapters;
  }
}

class FakeDirectory implements PodcastDirectory {
  FakeDirectory({this.results});

  final searches = <String>[];
  var trendingCalls = 0;

  /// Fails like a phone offline.
  bool offline = false;

  /// What every search finds; by default, [dartPodcast] for "dart".
  final List<Podcast>? results;

  /// Each answer waits for it, like a slow network.
  Future<void>? slow;

  /// What Trending answers with while it is set, for example no key.
  Exception? trendingError;

  @override
  Future<List<Podcast>> search(String term, {int max = 30}) async {
    searches.add(term);
    await slow;
    if (results case final results?) return results;
    return term.contains('dart') ? [dartPodcast] : const [];
  }

  @override
  Future<List<Podcast>> trending({int max = 30}) async {
    trendingCalls++;
    await slow;
    if (trendingError case final error?) throw error;
    if (offline) throw const SocketException('offline');
    return [trendingPodcast, dartPodcast];
  }
}

/// The network side of feeds: serves [feed], and answers 304 when the
/// `ETag` sent matches [etag].
class FakeFeedFetcher implements FeedFetcher {
  FakeFeedFetcher({this.etag, PodcastFeed? feed})
    : feed =
          feed ??
          PodcastFeed(
            episodes: [nullSafetyEpisode, olderEpisode],
            podcast: dartPodcast,
          );

  /// Fails like a phone offline.
  bool offline = false;

  final requests = <FeedRequest>[];

  String? etag;
  PodcastFeed feed;

  /// Each answer waits for it, like a slow network.
  Future<void>? slow;

  @override
  Future<FeedFetch> fetchFeed(
    Uri feedUrl, {
    String? etag,
    String? lastModified,
  }) async {
    requests.add(FeedRequest(etag: etag, url: feedUrl));
    await slow;
    if (offline) throw const SocketException('offline');
    if (etag != null && etag == this.etag) return const FeedNotModified();
    return FeedFetched(feed, etag: this.etag);
  }
}

/// Always answers [id].
class FakeItunesIdLookup implements ItunesIdLookup {
  FakeItunesIdLookup(this.id);

  final asked = <Podcast>[];

  final int? id;

  @override
  Future<int?> itunesIdFor(Podcast podcast) async {
    asked.add(podcast);
    return id;
  }
}

/// Apple ratings by Apple id; records what was asked.
class FakeRatingSource implements AppleRatingSource {
  FakeRatingSource([this.ratings = const {}]);

  final asked = <int>[];

  /// Fails like a phone offline.
  bool fail = false;

  final Map<int, AppleRating> ratings;

  @override
  Future<AppleRating?> ratingFor(int itunesId) async {
    asked.add(itunesId);
    if (fail) throw const SocketException('offline');
    return ratings[itunesId];
  }
}
