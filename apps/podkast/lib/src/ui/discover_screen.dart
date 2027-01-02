import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_ui/content_message.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/setup_card.dart';
import 'package:shared_ui/typed_search.dart';

import '../data/source_failure.dart';
import '../library/trending_store.dart';
import '../models/podcast.dart';
import '../providers/feeds.dart';
import '../providers/state.dart';
import 'app_logo.dart';
import 'artwork.dart';
import 'key_screen.dart';
import 'player/player_frame.dart';
import 'podcast/podcast_screen.dart';
import 'search_result_details.dart';
import 'texts.dart';

/// "Find podcasts": trending podcasts, or search results while typing, to
/// open or subscribe to.
class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() {
    return _DiscoverScreenState();
  }
}

/// The card of the key, if it is missing or refused, then the podcasts found by
/// [query]. Null: the trending ones.
class _Body extends ConsumerWidget {
  const _Body({required this.query});

  final String? query;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final problem = _keyProblem(context.texts, ref);
    return LogoRefresh(
      refreshing: _isLoading(ref),
      child: CustomScrollView(
        slivers: [
          if (problem != null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(screenMargin, 8, screenMargin, 8),
              sliver: SliverToBoxAdapter(
                child: SetupCard(
                  action: context.texts.enterKey,
                  icon: Icons.key,
                  onAction: () => Navigator.of(context).push(KeyScreen.route(isTarget: true)),
                  text: problem,
                ),
              ),
            ),
          SliverSafeArea(
            left: false,
            right: false,
            sliver: switch (query) {
              final query? => _Results(query),
              null => const _Trending(),
            },
            top: false,
          ),
        ],
      ),
    );
  }

  bool _isLoading(WidgetRef ref) {
    final query = this.query;
    if (query != null) return ref.watch(searchResultsProvider(query)).isLoading;
    // Never fetched: the first refresh is on its way, or it ended with
    // nothing to list.
    return switch (ref.watch(trendingRefreshProvider)) {
      AsyncError() || AsyncData(value: TrendingAnswer.empty) => false,
      _ => ref.watch(trendingPodcastsProvider).value == null,
    };
  }

  /// What the user must do about the key, or null. A list read before does not
  /// hide it.
  String? _keyProblem(
    PodkastTexts texts,
    WidgetRef ref,
  ) {
    if (ref.watch(podcastIndexCredentialsProvider) == null) return texts.enterKeyText;
    return switch (ref.watch(trendingRefreshProvider)) {
      AsyncError(error: BadStatus(statusCode: StatusCode.unauthorized)) => texts.indexRefusedKey,
      _ => null,
    };
  }
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final _searchController = TextEditingController();

  /// Longer than in Meteok: each search asks two directories, up to two times each.
  final _typedSearch = TypedSearch(
    minLength: 3,
    pause: const Duration(milliseconds: 700),
  );

  @override
  Widget build(BuildContext context) {
    // Entered in the settings: Trending can be read now.
    ref.listen(
      podcastIndexCredentialsProvider,
      (_, credentials) {
        if (credentials == null) return;
        ref.read(trendingRefreshProvider.notifier).refresh();
      },
    );
    return PlayerFrame(
      builder: (context, bottomBar) => Scaffold(
        appBar: AppBar(
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(72),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(screenMargin, 8, screenMargin, 8),
              child: SearchBar(
                controller: _searchController,
                hintText: context.texts.searchHint,
                leading: const Icon(Icons.search),
                onChanged: _typedSearch.type,
                onSubmitted: _typedSearch.submit,
              ),
            ),
          ),
          title: Text(context.texts.findPodcasts),
        ),
        body: ListenableBuilder(
          builder: (_, _) => _Body(query: _typedSearch.query),
          listenable: _typedSearch,
        ),
        bottomNavigationBar: bottomBar,
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _typedSearch.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Stale (or never fetched): fetch "Trending" again, after the first
    // frame (a provider can't change while widgets build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(trendingRefreshProvider.notifier).refresh(force: false);
      }
    });
  }
}

/// In place of the podcasts: why they could not be read.
class _Failure extends StatelessWidget {
  const _Failure(
    this.error, {
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SliverContentMessage(
      ContentMessage.failed(
        onRetry: onRetry,
        text: switch (error) {
          final SourceFailure failure => _problem(context.texts, failure),
          _ => context.texts.searchNotReached,
        },
      ),
    );
  }
}

/// The [podcasts] under their [title].
class _PodcastList extends StatelessWidget {
  const _PodcastList({
    required this.podcasts,
    required this.title,
  });

  final List<Podcast> podcasts;
  final String title;

  @override
  Widget build(BuildContext context) {
    return SliverList.builder(
      itemBuilder: (context, index) {
        if (index == 0) return SectionHeading(title);
        final podcast = podcasts[index - 1];
        return ListTile(
          isThreeLine: podcast.author != null,
          leading: Artwork(url: podcast.artworkUrl),
          onTap: () => _open(context, podcast),
          subtitle: Column(
            crossAxisAlignment: .start,
            children: [
              if (podcast.author case final author?)
                Text(
                  author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              Text(
                resultDetails(context.texts, podcast),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          title: Text(
            podcast.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: podcast.foundBy.isEmpty ? null : FoundBy(podcast.foundBy),
        );
      },
      itemCount: podcasts.length + 1,
    );
  }

  void _open(
    BuildContext context,
    Podcast podcast,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PodcastScreen(
          podcast: podcast,
          // Browsing: episodes are listed for information only.
          readOnly: true,
        ),
      ),
    );
  }
}

/// The podcasts found by [query].
class _Results extends ConsumerWidget {
  const _Results(this.query);

  final String query;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    return switch (ref.watch(searchResultsProvider(query))) {
      AsyncData(value: final podcasts) when podcasts.isEmpty => SliverContentMessage(
        ContentMessage(
          icon: Icons.search_off,
          text: context.texts.noPodcastsFound(query: query),
        ),
      ),
      AsyncData(value: final podcasts) => _PodcastList(
        podcasts: podcasts,
        title: context.texts.results,
      ),
      AsyncError(:final error) => _Failure(
        error,
        onRetry: () => ref.invalidate(searchResultsProvider(query)),
      ),
      _ => const SliverToBoxAdapter(),
    };
  }
}

/// The podcasts of the moment.
class _Trending extends ConsumerWidget {
  const _Trending();

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final podcasts = ref.watch(trendingPodcastsProvider).value;
    return switch ((podcasts, ref.watch(trendingRefreshProvider))) {
      // The card tells it.
      (
        null,
        AsyncError(
          error: NoPodcastIndexKey() || BadStatus(statusCode: StatusCode.unauthorized),
        ),
      ) =>
        const SliverToBoxAdapter(),
      (null, AsyncError(:final error)) => _Failure(
        error,
        onRetry: () => ref.read(trendingRefreshProvider.notifier).refresh(),
      ),
      ([], _) || (null, AsyncData(value: TrendingAnswer.empty)) => SliverContentMessage(
        ContentMessage(
          icon: Icons.search_off,
          text: context.texts.nothingTrending,
        ),
      ),
      (null, _) => const SliverToBoxAdapter(),
      (final podcasts?, _) => _PodcastList(
        podcasts: podcasts,
        title: context.texts.trending,
      ),
    };
  }
}

String _problem(
  PodkastTexts texts,
  SourceFailure failure,
) {
  return switch (failure) {
    AnswerNotRead() => texts.searchNotReached,
    BadStatus(statusCode: StatusCode.unauthorized) => texts.indexRefusedKey,
    BadStatus() => texts.searchNotReached,
    NoPodcastIndexKey() => texts.keyMissing,
    RequestRejected(:final reason) => reason ?? texts.requestRejected,
    UnreadableAnswer() => texts.unexpectedFormat,
  };
}
