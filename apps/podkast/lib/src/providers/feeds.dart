/// What the podcast pages and Find podcasts show, as providers: live data
/// from the database, and the state of the last refresh.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_app/providers.dart';
import 'package:shared_result/result.dart';

import '../data/rss_feed.dart';
import '../library/library_order.dart';
import '../library/podcast_stats.dart';
import '../library/shareable_podcasts.dart';
import '../library/trending_store.dart';
import '../models/addresses.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import '../ratings/apple_ratings.dart';
import 'services.dart';
import 'state.dart';

/// The Apple Podcasts rating of an online podcast, or null.
final appleRatingProvider = FutureProvider.autoDispose
    .family<AppleRating?, Podcast>(
      (ref, podcast) => ref.watch(ratingsProvider).ratingFor(podcast),
    );

/// The last refresh of a podcast's episodes: null before any, loading,
/// done, or failed (e.g. offline: what's shown may be old).
final feedRefreshProvider = NotifierProvider.autoDispose
    .family<FeedRefresh, AsyncValue<void>?, Podcast>(FeedRefresh.new);

/// The latest episodes of the subscriptions, newest first, live.
final latestEpisodesProvider = StreamProvider.autoDispose<List<PodcastEpisode>>(
  (ref) => ref.watch(feedsProvider).watchLatest(),
);

/// Started and unplayed episodes, by podcast (online and on the device),
/// live: the line under each tile.
final listeningCountsProvider =
    StreamProvider.autoDispose<Map<FeedUrl, ListeningCounts>>(
      (ref) => ref.watch(feedsProvider).watchCounts(),
    );

/// How many episodes of an online podcast have a file in the folder, live.
final offlineCountProvider = Provider.autoDispose.family<int, Podcast>((
  ref,
  podcast,
) {
  if (podcast.feedUrl.isFolder) return 0;
  // The files change with the shows of the folder.
  ref.watch(localFolderProvider);
  final library = ref.watch(localLibraryProvider);
  final feed = ref.watch(podcastFeedProvider(podcast)).value;
  return [...?feed?.episodes]
      .where((e) => library.fileOf(PodcastEpisode(podcast, e)) != null)
      .length;
});

/// A podcast and its episodes, live. Null while never read.
final podcastFeedProvider = StreamProvider.autoDispose
    .family<PodcastFeed?, Podcast>(
      (ref, podcast) =>
          ref.watch(episodeSourceProvider(podcast.feedUrl)).watch(podcast),
    );

/// The listening summary of a podcast, live.
final podcastStatsProvider = StreamProvider.autoDispose
    .family<PodcastStats, Podcast>(
      (ref, podcast) =>
          ref.watch(episodeSourceProvider(podcast.feedUrl)).watchStats(podcast),
    );

/// The results of the directories for a search (3 letters or more).
final searchResultsProvider = FutureProvider.autoDispose
    .family<List<Podcast>, String>(
      (ref, query) async =>
          valueOrThrow(await ref.watch(directoryProvider).search(query)),
    );

/// The subscriptions that a link can have, in the order of the library. Read
/// once: the list must not move while the user chooses.
final shareablePodcastsProvider = FutureProvider.autoDispose<ShareablePodcasts>(
  (ref) => ShareablePodcasts.of(
    inLibraryOrder(
      ref.read(subscriptionsProvider).podcasts,
      ref.read(libraryOrderProvider).positions,
    ),
    ref.watch(feedLookupProvider),
  ),
);

/// Podcast Index's "Trending", stored: live, null while never fetched.
final trendingPodcastsProvider = StreamProvider.autoDispose<List<Podcast>?>(
  (ref) => ref.watch(trendingProvider).watch(),
);

/// The last refresh of "Trending" (see [feedRefreshProvider]).
final trendingRefreshProvider =
    NotifierProvider.autoDispose<TrendingRefresh, AsyncValue<TrendingAnswer>?>(
      TrendingRefresh.new,
    );

/// The refresh of [podcast]: see [feedRefreshProvider].
class FeedRefresh extends Notifier<AsyncValue<void>?> with _LastRefresh<void> {
  FeedRefresh(this.podcast);

  final Podcast podcast;

  @override
  AsyncValue<void>? build() => null;

  /// Reads the episodes again; without [force], only when stale.
  Future<void> refresh({bool force = true}) => _run(
    () => ref
        .read(episodeSourceProvider(podcast.feedUrl))
        .refresh(podcast, force: force),
  );
}

/// The refresh of "Trending": see [trendingRefreshProvider].
class TrendingRefresh extends Notifier<AsyncValue<TrendingAnswer>?>
    with _LastRefresh<TrendingAnswer> {
  @override
  AsyncValue<TrendingAnswer>? build() => null;

  Future<void> refresh({bool force = true}) =>
      _run(() => ref.read(trendingProvider).refresh(force: force));
}

/// The state of a refresh: only the newest one gives the result.
mixin _LastRefresh<T> {
  /// The number of refreshes started.
  var _started = 0;

  Ref get ref;

  AsyncValue<T>? get state;

  set state(AsyncValue<T>? value);

  Future<void> _run(Future<Result<T, Failure>> Function() read) async {
    _started++;
    final run = _started;
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      () async => valueOrThrow(await read()),
    );
    // The page can close during the refresh: then nobody reads the result.
    if (ref.mounted && run == _started) state = result;
  }
}
