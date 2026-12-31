/// Stand-ins for the network: Podcast Index, RSS feeds, chapters files,
/// Apple.
library;

import 'dart:async';

import 'package:podkast/src/data/chapters_file.dart';
import 'package:podkast/src/data/podcast_index_client.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/chapter.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/versions.dart';
import 'package:podkast/src/ratings/apple_ratings.dart';
import 'package:shared_result/result.dart';

import 'fixtures.dart';

/// A request of a feed, with the `ETag` sent.
extension type const FeedRequest._(({ETag? etag, FeedUrl url}) _value) {
  const FeedRequest({
    required ETag? etag,
    required FeedUrl url,
  }) : this._((etag: etag, url: url));

  ETag? get etag {
    return _value.etag;
  }

  FeedUrl get url {
    return _value.url;
  }
}

/// Serves [chapters] for every chapters file; records what was asked.
class FakeChaptersFetcher implements ChaptersFileFetcher {
  FakeChaptersFetcher({this.chapters = const []});

  final asked = <ChaptersUrl>[];

  /// Fails like a phone offline.
  bool offline = false;

  List<Chapter> chapters;

  /// While set, each download waits for it: a slow server.
  Future<void>? slow;

  @override
  Future<Result<List<Chapter>, SourceFailure>> fetchChapters(ChaptersUrl url) async {
    asked.add(url);
    await slow;
    if (offline) return const Err(offlineFailure);
    return Ok(chapters);
  }
}

class FakeDirectory implements PodcastDirectory {
  FakeDirectory({
    this.results,
    this.trends,
  });

  final searches = <String>[];
  var trendingCalls = 0;

  /// Fails like a phone offline.
  bool offline = false;

  /// What every search finds; by default, [dartPodcast] for "dart".
  final List<Podcast>? results;

  /// Each answer waits for it, like a slow network.
  Future<void>? slow;

  /// What Trending answers with while it is set, for example no key.
  SourceFailure? trendingFailure;

  /// What Trending lists; by default, [trendingPodcast] and [dartPodcast].
  final List<Podcast>? trends;

  @override
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max = 30,
  }) async {
    searches.add(term);
    await slow;
    if (results case final results?) return Ok(results);
    return Ok(term.contains('dart') ? [dartPodcast] : const []);
  }

  @override
  Future<Result<List<Podcast>, SourceFailure>> trending({int max = 30}) async {
    trendingCalls++;
    await slow;
    if (trendingFailure case final failure?) return Err(failure);
    if (offline) return const Err(offlineFailure);
    return Ok(trends ?? [trendingPodcast, dartPodcast]);
  }
}

/// The network side of feeds: serves [feed], and answers 304 when the
/// `ETag` sent matches [etag].
class FakeFeedFetcher implements FeedFetcher {
  FakeFeedFetcher({
    this.etag,
    PodcastFeed? feed,
  }) : feed =
           feed ??
           PodcastFeed(
             episodes: [nullSafetyEpisode, olderEpisode],
             podcast: dartPodcast,
           );

  /// Fails like a phone offline.
  bool offline = false;

  final requests = <FeedRequest>[];

  ETag? etag;
  PodcastFeed feed;

  /// Each answer waits for it, like a slow network.
  Future<void>? slow;

  @override
  Future<Result<FeedFetch, SourceFailure>> fetchFeed(
    FeedUrl feedUrl, {
    ETag? etag,
    LastModified? lastModified,
  }) async {
    requests.add(FeedRequest(etag: etag, url: feedUrl));
    await slow;
    if (offline) return const Err(offlineFailure);
    if (etag != null && etag == this.etag) return const Ok(FeedNotModified());
    return Ok(FeedFetched(feed, etag: this.etag));
  }
}

/// Lists the feeds of [listed]; offline for the ones of [notChecked].
class FakeFeedLookup implements FeedLookup {
  FakeFeedLookup({
    this.listed = const {},
    this.notChecked = const {},
  });

  final asked = <FeedUrl>[];

  final Set<FeedUrl> listed;
  final Set<FeedUrl> notChecked;

  @override
  Future<Result<bool, SourceFailure>> lists(FeedUrl feed) async {
    asked.add(feed);
    if (notChecked.contains(feed)) return const Err(offlineFailure);
    return Ok(listed.contains(feed));
  }
}

/// Always answers [id].
class FakeItunesIdLookup implements ItunesIdLookup {
  FakeItunesIdLookup(this.id);

  final asked = <Podcast>[];

  final ItunesId? id;

  @override
  Future<Result<ItunesId?, SourceFailure>> itunesIdFor(Podcast podcast) async {
    asked.add(podcast);
    return Ok(id);
  }
}

/// Apple ratings by Apple id; records what was asked.
class FakeRatingSource implements AppleRatingSource {
  FakeRatingSource([this.ratings = const {}]);

  final asked = <ItunesId>[];

  /// Fails like a phone offline.
  bool fail = false;

  final Map<ItunesId, AppleRating> ratings;

  @override
  Future<Result<AppleRating?, SourceFailure>> ratingFor(ItunesId itunesId) async {
    asked.add(itunesId);
    if (fail) return const Err(offlineFailure);
    return Ok(ratings[itunesId]);
  }
}
