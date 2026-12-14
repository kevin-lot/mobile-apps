import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/setup_card.dart';

import '../data/podcast_index_client.dart';
import '../models/podcast.dart';
import '../providers/feeds.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'app_logo.dart';
import 'artwork.dart';
import 'player/player_frame.dart';
import 'podcast/podcast_screen.dart';
import 'podcast_index_key_tile.dart';
import 'search_result_details.dart';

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

  final _searchController = TextEditingController();

  /// What's searched; empty: trending.
  String _query = '';

  Timer? _debounceTimer;

  @override
  Widget build(BuildContext context) {
    // Entered from the card: Trending can be read now.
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

  Widget _error(Object error) => _Message(
    icon: Icons.cloud_off,
    onRetry: _retry,
    text: switch (error) {
      PodcastIndexException(statusCode: null, :final message) => message,
      PodcastIndexException(statusCode: 401) =>
        'Podcast Index rejected the API credentials.',
      _ => 'Could not reach the podcast directory.',
    },
  );

  /// Trending needs the key of the user: the search works without it.
  Widget _keyCard(String text) => Align(
    alignment: .topCenter,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: SetupCard(
        action: 'Enter the key',
        icon: Icons.key,
        onAction: () =>
            podcastIndexKeyForm(ref.read(podcastIndexKeyProvider))
                .show(context),
        text: text,
      ),
    ),
  );

  Widget _list(String title, List<Podcast> podcasts) => ListView.builder(
    itemBuilder: (context, index) {
      if (index == 0) {
        return ListTile(
          title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        );
      }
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
    return LogoRefresh(
      refreshing: results.isLoading,
      child: switch (results) {
        AsyncData(value: final podcasts) when podcasts.isEmpty => _Message(
          icon: Icons.search_off,
          text: 'No podcasts found for “$_query”.',
        ),
        AsyncData(value: final podcasts) => _list('Results', podcasts),
        AsyncError(:final error) => _error(error),
        _ => const SizedBox.expand(),
      },
    );
  }

  Widget _trendingBody() {
    final podcasts = ref.watch(trendingPodcastsProvider).value;
    final refresh = ref.watch(trendingRefreshProvider);
    return LogoRefresh(
      // Never fetched: the first refresh is on its way, or failed.
      refreshing: podcasts == null && refresh is! AsyncError,
      child: switch ((podcasts, refresh)) {
        (null, AsyncError(error: PodcastIndexKeyMissing())) => _keyCard(
          'Enter your Podcast Index key to see the trending podcasts.',
        ),
        (null, AsyncError(error: PodcastIndexException(statusCode: 401))) =>
          _keyCard('Podcast Index refused your key.'),
        (null, AsyncError(:final error)) => _error(error),
        (null, _) => const SizedBox.expand(),
        ([], _) => const _Message(
          icon: Icons.search_off,
          text: 'Nothing trending right now.',
        ),
        (final podcasts?, _) => _list('Trending', podcasts),
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.onRetry});

  final IconData icon;
  final VoidCallback? onRetry;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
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
    );
  }
}
