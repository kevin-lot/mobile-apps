import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/setup_card.dart';

import '../data/source_failure.dart';
import '../models/podcast.dart';
import '../providers/feeds.dart';
import '../providers/state.dart';
import 'app_logo.dart';
import 'artwork.dart';
import 'player/player_frame.dart';
import 'podcast/podcast_screen.dart';
import 'search_result_details.dart';
import 'settings_screen.dart';

const _notReached = 'Can’t reach the podcast directory.';

/// "Find podcasts": trending podcasts, or search results while typing, to
/// open or subscribe to.
class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  /// Shorter queries aren't sent: too vague, and they'd fire while typing.
  static const minQueryLength = 3;

  /// Wait this long after the last keystroke before searching.
  static const _debounce = Duration(milliseconds: 700);

  static const _nothing = SliverToBoxAdapter();

  final _searchController = TextEditingController();

  /// What's searched; empty: trending.
  String _query = '';

  Timer? _debounceTimer;

  @override
  Widget build(BuildContext context) {
    // Entered in the settings: Trending can be read now.
    ref.listen(podcastIndexCredentialsProvider, (_, credentials) {
      if (credentials == null) return;
      ref.read(trendingRefreshProvider.notifier).refresh();
    });
    return PlayerFrame(
      builder: (context, bottomBar) => Scaffold(
        appBar: AppBar(
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(72),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                screenMargin,
                8,
                screenMargin,
                8,
              ),
              child: SearchBar(
                controller: _searchController,
                hintText: 'Search podcasts (3+ letters)',
                leading: const Icon(Icons.search),
                onChanged: _onQueryChanged,
                onSubmitted: (value) {
                  _debounceTimer?.cancel();
                  _runQuery(value);
                },
              ),
            ),
          ),
          title: const Text('Find podcasts'),
        ),
        body: _query.isEmpty ? _trendingBody() : _searchBody(),
        bottomNavigationBar: bottomBar,
      ),
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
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

  /// The card of the key, if it is missing or refused, then [content].
  Widget _body({required Widget content, required bool refreshing}) {
    final problem = _keyProblem();
    return LogoRefresh(
      refreshing: refreshing,
      child: CustomScrollView(
        slivers: [
          if (problem != null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                screenMargin,
                8,
                screenMargin,
                8,
              ),
              sliver: SliverToBoxAdapter(
                child: SetupCard(
                  action: 'Enter the key',
                  icon: Icons.key,
                  onAction: () => Navigator.of(context).push(
                    SettingsScreen.route(
                      target: SettingsScreen.podcastIndexKeyLine,
                    ),
                  ),
                  text: problem,
                ),
              ),
            ),
          SliverSafeArea(
            left: false,
            right: false,
            sliver: content,
            top: false,
          ),
        ],
      ),
    );
  }

  Widget _error(Object error) => _Message(
    icon: Icons.cloud_off,
    onRetry: _retry,
    text: switch (error) {
      final SourceFailure failure => _problem(failure),
      _ => _notReached,
    },
  );

  /// What the user must do about the key, or null. A list read before does not
  /// hide it.
  String? _keyProblem() {
    if (ref.watch(podcastIndexCredentialsProvider) == null) {
      return 'Enter your Podcast Index key for more results and the trending '
          'podcasts.';
    }
    return switch (ref.watch(trendingRefreshProvider)) {
      AsyncError(error: BadStatus(statusCode: StatusCode.unauthorized)) =>
        'Podcast Index refused your key.',
      _ => null,
    };
  }

  Widget _list(String title, List<Podcast> podcasts) => SliverList.builder(
    itemBuilder: (context, index) {
      if (index == 0) return SectionHeading(title);
      final podcast = podcasts[index - 1];
      return ListTile(
        isThreeLine: podcast.author != null,
        leading: Artwork(url: podcast.artworkUrl),
        onTap: () => _open(podcast),
        subtitle: Column(
          crossAxisAlignment: .start,
          children: [
            if (podcast.author case final author?)
              Text(author, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              resultDetails(podcast),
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

  void _onQueryChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounce, () => _runQuery(value));
  }

  void _open(Podcast podcast) {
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

  void _retry() {
    if (_query.isEmpty) {
      ref.read(trendingRefreshProvider.notifier).refresh();
      return;
    }
    ref.invalidate(searchResultsProvider(_query));
  }

  void _runQuery(String value) {
    var query = value.trim();
    // Too short: keep showing trending rather than searching.
    if (query.length < minQueryLength) query = '';
    if (query == _query) return;
    setState(() => _query = query);
  }

  Widget _searchBody() {
    final results = ref.watch(searchResultsProvider(_query));
    return _body(
      content: switch (results) {
        AsyncData(value: final podcasts) when podcasts.isEmpty => _Message(
          icon: Icons.search_off,
          text: 'No podcasts found for “$_query”.',
        ),
        AsyncData(value: final podcasts) => _list('Results', podcasts),
        AsyncError(:final error) => _error(error),
        _ => _nothing,
      },
      refreshing: results.isLoading,
    );
  }

  Widget _trendingBody() {
    final podcasts = ref.watch(trendingPodcastsProvider).value;
    final refresh = ref.watch(trendingRefreshProvider);
    return _body(
      content: switch ((podcasts, refresh)) {
        // The card tells it.
        (
          null,
          AsyncError(
            error: NoPodcastIndexKey() ||
                BadStatus(statusCode: StatusCode.unauthorized),
          ),
        ) =>
          _nothing,
        (null, AsyncError(:final error)) => _error(error),
        (null, _) => _nothing,
        ([], _) => const _Message(
          icon: Icons.search_off,
          text: 'Nothing trending right now.',
        ),
        (final podcasts?, _) => _list('Trending', podcasts),
      },
      // Never fetched: the first refresh is on its way, or failed.
      refreshing: podcasts == null && refresh is! AsyncError,
    );
  }
}

/// A sliver: a text in the middle of the place that is left.
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.onRetry});

  final IconData icon;
  final VoidCallback? onRetry;
  final String text;

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: .min,
            children: [
              Icon(icon, size: 48),
              const SizedBox(height: 16),
              Text(text, textAlign: .center),
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: onRetry,
                  child: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _problem(SourceFailure failure) => switch (failure) {
  AnswerNotRead() => _notReached,
  BadStatus(statusCode: StatusCode.unauthorized) =>
    'Podcast Index refused your key.',
  BadStatus() => _notReached,
  NoPodcastIndexKey() => 'Add your Podcast Index key in the settings.',
  RequestRejected(:final reason) => reason ?? 'Request rejected',
  UnreadableAnswer() => 'Unexpected response format',
};
