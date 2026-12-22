// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'feeds.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Apple Podcasts rating of an online podcast, or null.

@ProviderFor(appleRating)
final appleRatingProvider = AppleRatingFamily._();

/// The Apple Podcasts rating of an online podcast, or null.

final class AppleRatingProvider
    extends
        $FunctionalProvider<
          AsyncValue<AppleRating?>,
          AppleRating?,
          FutureOr<AppleRating?>
        >
    with $FutureModifier<AppleRating?>, $FutureProvider<AppleRating?> {
  /// The Apple Podcasts rating of an online podcast, or null.
  AppleRatingProvider._({
    required AppleRatingFamily super.from,
    required Podcast super.argument,
  }) : super(
         retry: null,
         name: r'appleRatingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$appleRatingHash();

  @override
  String toString() {
    return r'appleRatingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<AppleRating?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AppleRating?> create(Ref ref) {
    final argument = this.argument as Podcast;
    return appleRating(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AppleRatingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$appleRatingHash() => r'8149ecf71fcb11816f1b0b168ff086fb135f99de';

/// The Apple Podcasts rating of an online podcast, or null.

final class AppleRatingFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<AppleRating?>, Podcast> {
  AppleRatingFamily._()
    : super(
        retry: null,
        name: r'appleRatingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The Apple Podcasts rating of an online podcast, or null.

  AppleRatingProvider call(Podcast podcast) =>
      AppleRatingProvider._(argument: podcast, from: this);

  @override
  String toString() => r'appleRatingProvider';
}

/// The latest episodes of the subscriptions, newest first, live.

@ProviderFor(latestEpisodes)
final latestEpisodesProvider = LatestEpisodesProvider._();

/// The latest episodes of the subscriptions, newest first, live.

final class LatestEpisodesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<PodcastEpisode>>,
          List<PodcastEpisode>,
          Stream<List<PodcastEpisode>>
        >
    with
        $FutureModifier<List<PodcastEpisode>>,
        $StreamProvider<List<PodcastEpisode>> {
  /// The latest episodes of the subscriptions, newest first, live.
  LatestEpisodesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'latestEpisodesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$latestEpisodesHash();

  @$internal
  @override
  $StreamProviderElement<List<PodcastEpisode>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<PodcastEpisode>> create(Ref ref) {
    return latestEpisodes(ref);
  }
}

String _$latestEpisodesHash() => r'69a7d3e9d999893b00829d277ae2da4d0fc2a2a9';

/// Started and unplayed episodes, by podcast (online and on the device),
/// live: the line under each tile.

@ProviderFor(listeningCounts)
final listeningCountsProvider = ListeningCountsProvider._();

/// Started and unplayed episodes, by podcast (online and on the device),
/// live: the line under each tile.

final class ListeningCountsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<Uri, ListeningCounts>>,
          Map<Uri, ListeningCounts>,
          Stream<Map<Uri, ListeningCounts>>
        >
    with
        $FutureModifier<Map<Uri, ListeningCounts>>,
        $StreamProvider<Map<Uri, ListeningCounts>> {
  /// Started and unplayed episodes, by podcast (online and on the device),
  /// live: the line under each tile.
  ListeningCountsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'listeningCountsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$listeningCountsHash();

  @$internal
  @override
  $StreamProviderElement<Map<Uri, ListeningCounts>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<Uri, ListeningCounts>> create(Ref ref) {
    return listeningCounts(ref);
  }
}

String _$listeningCountsHash() => r'048f106d320ab86a6f4d64f7673ff6ede3f079a3';

/// How many episodes of an online podcast have a file in the folder, live.

@ProviderFor(offlineCount)
final offlineCountProvider = OfflineCountFamily._();

/// How many episodes of an online podcast have a file in the folder, live.

final class OfflineCountProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// How many episodes of an online podcast have a file in the folder, live.
  OfflineCountProvider._({
    required OfflineCountFamily super.from,
    required Podcast super.argument,
  }) : super(
         retry: null,
         name: r'offlineCountProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$offlineCountHash();

  @override
  String toString() {
    return r'offlineCountProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    final argument = this.argument as Podcast;
    return offlineCount(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is OfflineCountProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$offlineCountHash() => r'864cdfc1311d56929408023377e45002308641e0';

/// How many episodes of an online podcast have a file in the folder, live.

final class OfflineCountFamily extends $Family
    with $FunctionalFamilyOverride<int, Podcast> {
  OfflineCountFamily._()
    : super(
        retry: null,
        name: r'offlineCountProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// How many episodes of an online podcast have a file in the folder, live.

  OfflineCountProvider call(Podcast podcast) =>
      OfflineCountProvider._(argument: podcast, from: this);

  @override
  String toString() => r'offlineCountProvider';
}

/// A podcast and its episodes, live. Null while never read.

@ProviderFor(podcastFeed)
final podcastFeedProvider = PodcastFeedFamily._();

/// A podcast and its episodes, live. Null while never read.

final class PodcastFeedProvider
    extends
        $FunctionalProvider<
          AsyncValue<PodcastFeed?>,
          PodcastFeed?,
          Stream<PodcastFeed?>
        >
    with $FutureModifier<PodcastFeed?>, $StreamProvider<PodcastFeed?> {
  /// A podcast and its episodes, live. Null while never read.
  PodcastFeedProvider._({
    required PodcastFeedFamily super.from,
    required Podcast super.argument,
  }) : super(
         retry: null,
         name: r'podcastFeedProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$podcastFeedHash();

  @override
  String toString() {
    return r'podcastFeedProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<PodcastFeed?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<PodcastFeed?> create(Ref ref) {
    final argument = this.argument as Podcast;
    return podcastFeed(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PodcastFeedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$podcastFeedHash() => r'2359f5acef400764465a76810c900426a0a41308';

/// A podcast and its episodes, live. Null while never read.

final class PodcastFeedFamily extends $Family
    with $FunctionalFamilyOverride<Stream<PodcastFeed?>, Podcast> {
  PodcastFeedFamily._()
    : super(
        retry: null,
        name: r'podcastFeedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// A podcast and its episodes, live. Null while never read.

  PodcastFeedProvider call(Podcast podcast) =>
      PodcastFeedProvider._(argument: podcast, from: this);

  @override
  String toString() => r'podcastFeedProvider';
}

/// The listening summary of a podcast, live.

@ProviderFor(podcastStats)
final podcastStatsProvider = PodcastStatsFamily._();

/// The listening summary of a podcast, live.

final class PodcastStatsProvider
    extends
        $FunctionalProvider<
          AsyncValue<PodcastStats>,
          PodcastStats,
          Stream<PodcastStats>
        >
    with $FutureModifier<PodcastStats>, $StreamProvider<PodcastStats> {
  /// The listening summary of a podcast, live.
  PodcastStatsProvider._({
    required PodcastStatsFamily super.from,
    required Podcast super.argument,
  }) : super(
         retry: null,
         name: r'podcastStatsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$podcastStatsHash();

  @override
  String toString() {
    return r'podcastStatsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<PodcastStats> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<PodcastStats> create(Ref ref) {
    final argument = this.argument as Podcast;
    return podcastStats(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PodcastStatsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$podcastStatsHash() => r'b7d61ad43a2f42a0d28b01201a57fd50287fff96';

/// The listening summary of a podcast, live.

final class PodcastStatsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<PodcastStats>, Podcast> {
  PodcastStatsFamily._()
    : super(
        retry: null,
        name: r'podcastStatsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The listening summary of a podcast, live.

  PodcastStatsProvider call(Podcast podcast) =>
      PodcastStatsProvider._(argument: podcast, from: this);

  @override
  String toString() => r'podcastStatsProvider';
}

/// Podcast Index results for [query] (3 letters or more).

@ProviderFor(searchResults)
final searchResultsProvider = SearchResultsFamily._();

/// Podcast Index results for [query] (3 letters or more).

final class SearchResultsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Podcast>>,
          List<Podcast>,
          FutureOr<List<Podcast>>
        >
    with $FutureModifier<List<Podcast>>, $FutureProvider<List<Podcast>> {
  /// Podcast Index results for [query] (3 letters or more).
  SearchResultsProvider._({
    required SearchResultsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'searchResultsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$searchResultsHash();

  @override
  String toString() {
    return r'searchResultsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Podcast>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Podcast>> create(Ref ref) {
    final argument = this.argument as String;
    return searchResults(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SearchResultsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$searchResultsHash() => r'8588f3095d8872a8b7832919f1ac32815e3bc512';

/// Podcast Index results for [query] (3 letters or more).

final class SearchResultsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<Podcast>>, String> {
  SearchResultsFamily._()
    : super(
        retry: null,
        name: r'searchResultsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Podcast Index results for [query] (3 letters or more).

  SearchResultsProvider call(String query) =>
      SearchResultsProvider._(argument: query, from: this);

  @override
  String toString() => r'searchResultsProvider';
}

/// Podcast Index's "Trending", stored: live, null while never fetched.

@ProviderFor(trendingPodcasts)
final trendingPodcastsProvider = TrendingPodcastsProvider._();

/// Podcast Index's "Trending", stored: live, null while never fetched.

final class TrendingPodcastsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Podcast>?>,
          List<Podcast>?,
          Stream<List<Podcast>?>
        >
    with $FutureModifier<List<Podcast>?>, $StreamProvider<List<Podcast>?> {
  /// Podcast Index's "Trending", stored: live, null while never fetched.
  TrendingPodcastsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trendingPodcastsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trendingPodcastsHash();

  @$internal
  @override
  $StreamProviderElement<List<Podcast>?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<Podcast>?> create(Ref ref) {
    return trendingPodcasts(ref);
  }
}

String _$trendingPodcastsHash() => r'2be4774a4c99b6b53f4f8b4c820cc597dbdcfb7f';

/// The last refresh of a podcast's episodes: null before any, loading,
/// done, or failed (e.g. offline: what's shown may be old).

@ProviderFor(FeedRefresh)
final feedRefreshProvider = FeedRefreshFamily._();

/// The last refresh of a podcast's episodes: null before any, loading,
/// done, or failed (e.g. offline: what's shown may be old).
final class FeedRefreshProvider
    extends $NotifierProvider<FeedRefresh, AsyncValue<void>?> {
  /// The last refresh of a podcast's episodes: null before any, loading,
  /// done, or failed (e.g. offline: what's shown may be old).
  FeedRefreshProvider._({
    required FeedRefreshFamily super.from,
    required Podcast super.argument,
  }) : super(
         retry: null,
         name: r'feedRefreshProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$feedRefreshHash();

  @override
  String toString() {
    return r'feedRefreshProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  FeedRefresh create() => FeedRefresh();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<void>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<void>?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is FeedRefreshProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$feedRefreshHash() => r'455c31e81eb8a33c75a4e7ff605e74c3101c9a40';

/// The last refresh of a podcast's episodes: null before any, loading,
/// done, or failed (e.g. offline: what's shown may be old).

final class FeedRefreshFamily extends $Family
    with
        $ClassFamilyOverride<
          FeedRefresh,
          AsyncValue<void>?,
          AsyncValue<void>?,
          AsyncValue<void>?,
          Podcast
        > {
  FeedRefreshFamily._()
    : super(
        retry: null,
        name: r'feedRefreshProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The last refresh of a podcast's episodes: null before any, loading,
  /// done, or failed (e.g. offline: what's shown may be old).

  FeedRefreshProvider call(Podcast podcast) =>
      FeedRefreshProvider._(argument: podcast, from: this);

  @override
  String toString() => r'feedRefreshProvider';
}

/// The last refresh of a podcast's episodes: null before any, loading,
/// done, or failed (e.g. offline: what's shown may be old).

abstract class _$FeedRefresh extends $Notifier<AsyncValue<void>?> {
  late final _$args = ref.$arg as Podcast;
  Podcast get podcast => _$args;

  AsyncValue<void>? build(Podcast podcast);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>?, AsyncValue<void>?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>?, AsyncValue<void>?>,
              AsyncValue<void>?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// The last refresh of "Trending" (see [FeedRefresh]).

@ProviderFor(TrendingRefresh)
final trendingRefreshProvider = TrendingRefreshProvider._();

/// The last refresh of "Trending" (see [FeedRefresh]).
final class TrendingRefreshProvider
    extends $NotifierProvider<TrendingRefresh, AsyncValue<void>?> {
  /// The last refresh of "Trending" (see [FeedRefresh]).
  TrendingRefreshProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trendingRefreshProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trendingRefreshHash();

  @$internal
  @override
  TrendingRefresh create() => TrendingRefresh();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<void>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<void>?>(value),
    );
  }
}

String _$trendingRefreshHash() => r'2421058077aba057c5022da38444994ffbf377c3';

/// The last refresh of "Trending" (see [FeedRefresh]).

abstract class _$TrendingRefresh extends $Notifier<AsyncValue<void>?> {
  AsyncValue<void>? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>?, AsyncValue<void>?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>?, AsyncValue<void>?>,
              AsyncValue<void>?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
