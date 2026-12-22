/// What the podcast pages and Find podcasts show, as providers: live data
/// from the database, and the state of the last refresh.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/rss_feed.dart';
import '../library/podcast_stats.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import '../ratings/apple_ratings.dart';
import 'services.dart';
import 'state.dart';

part 'feeds.g.dart';

/// The Apple Podcasts rating of an online podcast, or null.
@riverpod
Future<AppleRating?> appleRating(Ref ref, Podcast podcast) =>
    ref.watch(ratingsProvider).ratingFor(podcast);

/// The latest episodes of the subscriptions, newest first, live.
@riverpod
Stream<List<PodcastEpisode>> latestEpisodes(Ref ref) =>
    ref.watch(feedsProvider).watchLatest();

/// Started and unplayed episodes, by podcast (online and on the device),
/// live: the line under each tile.
@riverpod
Stream<Map<Uri, ListeningCounts>> listeningCounts(Ref ref) =>
    ref.watch(feedsProvider).watchCounts();

/// How many episodes of an online podcast have a file in the folder, live.
@riverpod
int offlineCount(Ref ref, Podcast podcast) {
  if (podcast.feedUrl.isScheme('file')) return 0;
  // The files change with the shows of the folder.
  ref.watch(localFolderProvider);
  final library = ref.watch(localLibraryProvider);
  final feed = ref.watch(podcastFeedProvider(podcast)).value;
  return [...?feed?.episodes]
      .where((e) => library.fileOf(PodcastEpisode(podcast, e)) != null)
      .length;
}

/// A podcast and its episodes, live. Null while never read.
@riverpod
Stream<PodcastFeed?> podcastFeed(Ref ref, Podcast podcast) =>
    ref.watch(episodeSourceProvider(podcast.feedUrl)).watch(podcast);

/// The listening summary of a podcast, live.
@riverpod
Stream<PodcastStats> podcastStats(Ref ref, Podcast podcast) =>
    ref.watch(episodeSourceProvider(podcast.feedUrl)).watchStats(podcast);

/// Podcast Index results for [query] (3 letters or more).
@riverpod
Future<List<Podcast>> searchResults(Ref ref, String query) =>
    ref.watch(directoryProvider).search(query);

/// Podcast Index's "Trending", stored: live, null while never fetched.
@riverpod
Stream<List<Podcast>?> trendingPodcasts(Ref ref) =>
    ref.watch(trendingProvider).watch();

/// The last refresh of a podcast's episodes: null before any, loading,
/// done, or failed (e.g. offline: what's shown may be old).
@riverpod
class FeedRefresh extends _$FeedRefresh with _LastRefresh {
  @override
  AsyncValue<void>? build(Podcast podcast) => null;

  /// Reads the episodes again; without [force], only when stale.
  Future<void> refresh({bool force = true}) => _run(
    () => ref
        .read(episodeSourceProvider(podcast.feedUrl))
        .refresh(podcast, force: force),
  );
}

/// The last refresh of "Trending" (see [FeedRefresh]).
@riverpod
class TrendingRefresh extends _$TrendingRefresh with _LastRefresh {
  @override
  AsyncValue<void>? build() => null;

  Future<void> refresh({bool force = true}) =>
      _run(() => ref.read(trendingProvider).refresh(force: force));
}

/// The state of a refresh: only the newest one gives the result.
mixin _LastRefresh {
  /// The number of refreshes started.
  var _started = 0;

  Ref get ref;

  AsyncValue<void>? get state;

  set state(AsyncValue<void>? value);

  Future<void> _run(Future<void> Function() read) async {
    final run = ++_started;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(read);
    // The page can close during the refresh: then nobody reads the result.
    if (ref.mounted && run == _started) state = result;
  }
}
