import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/episode_source.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/library/trending_store.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/providers/feeds.dart';
import 'package:podkast/src/providers/services.dart';
import 'package:shared_app/providers.dart';
import 'package:shared_result/result.dart';

import '../support/fakes.dart';

/// Each refresh waits for its own completer in [calls].
class _SlowSource implements EpisodeSource {
  final calls = <Completer<Result<void, RefreshFailure>>>[];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }

  @override
  Future<Result<void, RefreshFailure>> refresh(
    Podcast podcast, {
    bool force = false,
  }) {
    return (calls..add(Completer())).last.future;
  }
}

/// Each refresh waits for its own completer in [calls].
class _SlowTrending implements TrendingStore {
  final calls = <Completer<Result<TrendingAnswer, SourceFailure>>>[];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }

  @override
  Future<Result<TrendingAnswer, SourceFailure>> refresh({bool force = false}) {
    return (calls..add(Completer())).last.future;
  }
}

void main() {
  late _SlowSource source;
  late _SlowTrending trending;
  late ProviderContainer container;

  setUp(() {
    source = _SlowSource();
    trending = _SlowTrending();
    container = ProviderContainer(
      overrides: [
        episodeSourceProvider(dartPodcast.feedUrl).overrideWithValue(source),
        trendingProvider.overrideWithValue(trending),
      ],
      retry: noRetry,
    );
  });
  tearDown(() => container.dispose());

  FeedRefresh feedRefresh() {
    return container.read(feedRefreshProvider(dartPodcast).notifier);
  }

  // The page closes while the refresh runs: the provider is disposed.
  test(
    'a podcast refresh that ends after its page closes does not throw',
    () async {
      final page = container.listen(
        feedRefreshProvider(dartPodcast),
        (_, _) {},
      );
      final refreshing = feedRefresh().refresh();
      page.close();
      await container.pump();

      source.calls.single.complete(const Ok(null));
      await expectLater(refreshing, completes);
    },
  );

  test(
    'a Trending refresh that ends after its page closes does not throw',
    () async {
      final page = container.listen(trendingRefreshProvider, (_, _) {});
      final refreshing = container.read(trendingRefreshProvider.notifier).refresh();
      page.close();
      await container.pump();

      trending.calls.single.complete(const Ok(.listed));
      await expectLater(refreshing, completes);
    },
  );

  test(
    'a refresh that ends while its page is open gives its result',
    () async {
      final seen = <AsyncValue<void>?>[];
      container.listen(
        feedRefreshProvider(dartPodcast),
        (_, next) => seen.add(next),
      );
      final refreshing = feedRefresh().refresh();
      source.calls.single.complete(const Ok(null));
      await refreshing;
      expect(
        seen,
        [isA<AsyncLoading<void>>(), isA<AsyncData<void>>()],
      );
    },
  );

  // For example, the refresh at open, then a pull to refresh.
  test(
    'of two refreshes, the newer one gives the result',
    () async {
      container.listen(
        feedRefreshProvider(dartPodcast),
        (_, _) {},
      );
      final older = feedRefresh().refresh(force: false);
      final newer = feedRefresh().refresh();
      final [olderCall, newerCall] = source.calls;

      newerCall.complete(const Ok(null));
      await newer;
      olderCall.complete(const Err(FeedNotRead(offlineFailure)));
      await older;
      expect(
        container.read(feedRefreshProvider(dartPodcast)),
        isA<AsyncData<void>>(),
      );
    },
  );

  test(
    'of two Trending refreshes, the newer one gives the result',
    () async {
      container.listen(trendingRefreshProvider, (_, _) {});
      final notifier = container.read(trendingRefreshProvider.notifier);
      final older = notifier.refresh(force: false);
      final newer = notifier.refresh();
      final [olderCall, newerCall] = trending.calls;

      newerCall.complete(const Err(offlineFailure));
      await newer;
      olderCall.complete(const Ok(.listed));
      await older;
      expect(
        container.read(trendingRefreshProvider),
        isA<AsyncError<TrendingAnswer>>(),
      );
    },
  );
}
