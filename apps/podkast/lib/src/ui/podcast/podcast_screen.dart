/// A podcast’s page: header, then its episodes.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/load_failed.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/spinning_refresh.dart';
import 'package:shared_ui/text_link.dart';

import '../../data/rss_feed.dart' show PodcastFeed;
import '../../models/episode.dart';
import '../../models/podcast.dart';
import '../../models/podcast_episode.dart';
import '../../providers/feeds.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../artwork.dart';
import '../common.dart';
import '../formatting.dart';
import '../motion.dart';
import '../player/player_frame.dart';
import '../podcast_colors.dart';
import 'episode_tile.dart';
import 'feed_sources.dart';
import 'podcast_header.dart';
import 'podcast_stats.dart';
import 'scroll_to_row.dart';
import 'selection_bar.dart';

/// A podcast's details and episodes. Opened from Find podcasts it is
/// [readOnly]: no play, queue, download or selection.
class PodcastScreen extends ConsumerStatefulWidget {
  const PodcastScreen({
    super.key,
    required this.podcast,
    this.readOnly = false,
  });

  final Podcast podcast;
  final bool readOnly;

  @override
  ConsumerState<PodcastScreen> createState() => _PodcastScreenState();
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.savedAt});

  final DateTime savedAt;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        borderRadius: cardRadius,
        color: colors.secondaryContainer,
      ),
      margin: const EdgeInsets.fromLTRB(screenMargin, 0, screenMargin, 8),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(Icons.cloud_off, color: colors.onSecondaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Offline · episodes as of ${formatDate(savedAt)}. '
              'Downloaded ones play without network.',
              style: TextStyle(color: colors.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _PodcastScreenState extends ConsumerState<PodcastScreen> {
  /// Marks the podcast's episodes as seen (no longer new): read in
  /// [initState], as [dispose] can't use `ref`.
  late final Future<void> Function() _markSeen;

  /// What the player had when the page opened: the page scrolls to it. Null: it
  /// stays at the top.
  late final PodcastEpisode? _opening;

  final _scroll = ScrollToRow();

  /// The first list is on the screen: no more scroll after it.
  var _opened = false;

  /// The episode touched last while selecting: where a range starts.
  Episode? _anchor;

  /// The selected episodes; null when not selecting.
  Set<Episode>? _selection;

  FeedRefresh get _refresher =>
      ref.read(feedRefreshProvider(widget.podcast).notifier);

  @override
  Widget build(BuildContext context) {
    final feedValue = ref.watch(podcastFeedProvider(widget.podcast));
    final refreshFailed =
        ref.watch(feedRefreshProvider(widget.podcast))?.hasError ?? false;
    final feed = feedValue.value;
    final podcast = _merge(feed?.podcast, widget.podcast);
    final failed = feedValue.hasError || refreshFailed;

    final all = feed?.episodes ?? const <Episode>[];
    final hidePlayed = ref.watch(hidePlayedProvider);
    final played = ref.watch(playedEpisodesProvider(podcast));
    final playedCount = all.where((e) => played.contains(e.guid)).length;
    final items = hidePlayed
        ? [
            for (final e in all)
              if (!played.contains(e.guid)) e,
          ]
        : all;
    final selection = _selectionIn(items);
    if (!_opened && items.isNotEmpty) {
      _opened = true;
      final index = items.indexWhere((e) => e.guid == _opening?.episode.guid);
      if (index >= 0) _scrollTo(index, items.length);
    }
    // The colours of the podcast's tile.
    final look = widget.podcast.artworkUrl == null ? podcast : widget.podcast;
    final local = podcast.feedUrl.isScheme('file');
    // The files of its folder that are no episode of the feed: renamed, or
    // gone from it. They keep the show of the folder.
    final folder = ref.watch(localFolderProvider);
    final others = switch (folder.linkedFolders[podcast.feedUrl]) {
      final linked? when !local && !widget.readOnly && feed != null => [
        for (final PodcastFeed(podcast: show) in folder.shows ?? const [])
          if (show.feedUrl == linked)
            for (final file
                in ref
                    .read(localLibraryProvider)
                    .otherFiles(podcast.feedUrl, all))
              PodcastEpisode(show, file),
      ],
      _ => const <PodcastEpisode>[],
    };

    Widget episodes() {
      Widget fill(Widget child) => SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: child),
      );
      if (feed == null && failed) {
        return fill(LoadFailed(onRetry: _retry, text: 'Can’t load episodes.'));
      }
      // Never read yet: the loader shows the first refresh.
      if (feed == null) return const SliverToBoxAdapter();
      if (all.isEmpty) return fill(const Text('No episodes yet.'));
      if (items.isEmpty) {
        return fill(
          Column(
            mainAxisSize: .min,
            children: [
              const Text('Every episode is played.'),
              TextLink(
                'Show $playedCount played',
                onPressed: ref.read(hidePlayedProvider.notifier).toggle,
              ),
            ],
          ),
        );
      }
      return SliverList.separated(
        itemBuilder: (_, i) {
          final episode = items[i];
          return Entrance(
            key: episode.guid == _opening?.episode.guid ? _scroll.rowKey : null,
            index: i,
            child: EpisodeTile(
              item: PodcastEpisode(podcast, episode),
              onLongPress: widget.readOnly
                  ? null
                  : () => _select(items, episode),
              readOnly: widget.readOnly,
              selection: selection == null
                  ? null
                  : EpisodeSelection(
                      selected: selection.contains(episode),
                      onToggle: () => _select(items, episode),
                      onRange: () => _selectRange(items, episode),
                    ),
            ),
          );
        },
        itemCount: items.length,
        key: _scroll.listKey,
        separatorBuilder: (_, _) => const ListDivider(),
      );
    }

    return PlayerFrame(
      builder: (context, bottomBar) => PopScope(
        // Back ends selecting first.
        canPop: selection == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _endSelection();
        },
        child: Scaffold(
          appBar: SwitchingAppBar(
            child: selection == null
                ? AppBar(
                    key: const ValueKey('podcast-bar'),
                    title: Text(widget.podcast.title),
                  )
                : SelectionBar(
                    inOrder: items,
                    key: const ValueKey('selection-bar'),
                    onDone: _endSelection,
                    podcast: podcast,
                    selected: selection,
                  ),
          ),
          body: SpinningRefresh(
            mark: Artwork(
              fallbackTitle: podcast.title,
              size: SpinningRefresh.size,
              url: podcast.artworkUrl,
            ),
            onRefresh: _refresher.refresh,
            refreshing: feed == null && !failed,
            child: PodcastColors(
              podcast: look,
              child: EntranceStagger(
                child: Listener(
                  onPointerDown: (_) => _scroll.stop(),
                  child: CustomScrollView(
                    controller: _scroll.controller,
                    // A pull works on a short list too: not the default with a
                    // controller.
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: PodcastHeader(podcast: podcast),
                      ),
                      // Online podcasts only: a local folder is on the phone.
                      if (feed != null && !local)
                        SliverToBoxAdapter(
                          child: FeedSources(
                            episodes: all,
                            feedUrl: podcast.feedUrl,
                          ),
                        ),
                      if (all.isNotEmpty)
                        SliverToBoxAdapter(
                          child: PodcastStatsCard(
                            podcast: podcast,
                            readOnly: widget.readOnly,
                          ),
                        ),
                      if (feed?.cachedAt case final savedAt?
                          when refreshFailed && !local)
                        SliverToBoxAdapter(
                          child: _OfflineBanner(savedAt: savedAt),
                        ),
                      if (widget.readOnly)
                        const SliverToBoxAdapter(child: _ReadOnlyHint()),
                      episodes(),
                      if (others.isNotEmpty) ...[
                        const SliverToBoxAdapter(
                          child: SectionHeading('Other files on this phone'),
                        ),
                        SliverList.separated(
                          itemBuilder: (_, i) =>
                              EpisodeTile(item: others[i], readOnly: false),
                          itemCount: others.length,
                          separatorBuilder: (_, _) => const ListDivider(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: bottomBar,
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Episodes that arrived while the page was open were seen too.
    unawaited(_markSeen());
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final playing = ref.read(nowPlayingProvider);
    final here = playing?.podcast.feedUrl == widget.podcast.feedUrl;
    _opening = here && !widget.readOnly ? playing : null;
    final feeds = ref.read(feedsProvider);
    final url = widget.podcast.feedUrl;
    _markSeen = url.isScheme('file') ? () async {} : () => feeds.markSeen(url);
    // Stale (or never read): read the feed again, in the background. After
    // the first frame: a provider can't change while widgets build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refresher.refresh(force: false);
      unawaited(_markSeen());
    });
  }

  void _endSelection() => setState(() {
    _selection = null;
    _anchor = null;
  });

  /// After a failure with nothing to show: watch again, and refresh.
  void _retry() {
    ref.invalidate(podcastFeedProvider(widget.podcast));
    _refresher.refresh();
  }

  /// After the frame: the list must be laid out.
  void _scrollTo(int index, int count) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_scroll.show(context, count: count, index: index));
      });

  void _select(List<Episode> listed, Episode episode) => setState(() {
    _anchor = episode;
    final selection = {...?_selectionIn(listed)};
    if (!selection.remove(episode)) selection.add(episode);
    // Nothing left selected: back to the plain list.
    _selection = selection.isEmpty ? null : selection;
  });

  /// The selection without the episodes that left [listed], for example hidden
  /// as played: an action must not count them. Null when nothing is left.
  Set<Episode>? _selectionIn(List<Episode> listed) {
    final shown = {...?_selection}.intersection(listed.toSet());
    return shown.isEmpty ? null : shown;
  }

  /// Selects [listed] from the anchor to [episode], both included: the
  /// episodes as shown, played ones left out while they're hidden.
  void _selectRange(List<Episode> listed, Episode episode) => setState(() {
    final from = listed.indexOf(_anchor ?? episode);
    final to = listed.indexOf(episode);
    _anchor = episode;
    // The anchor no longer shown (played, now hidden): this one only.
    final start = from < 0 ? to : from;
    final (first, last) = start <= to ? (start, to) : (to, start);
    _selection = {...?_selectionIn(listed), ...listed.sublist(first, last + 1)};
  });
}

/// In the read-only page (from "Find podcasts"): where to act on episodes.
class _ReadOnlyHint extends StatelessWidget {
  const _ReadOnlyHint();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(screenMargin, 0, screenMargin, 8),
    child: Text(
      'Subscribe, then open it from your podcasts to play or download episodes.',
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  );
}

/// The feed's details, completed with what the directory knew (artwork,
/// Podcast Index id) when the feed lacks them.
Podcast _merge(Podcast? fromFeed, Podcast known) {
  if (fromFeed == null) return known;
  return Podcast(
    artworkUrl: fromFeed.artworkUrl ?? known.artworkUrl,
    author: fromFeed.author ?? known.author,
    description: fromFeed.description ?? known.description,
    feedUrl: known.feedUrl,
    id: known.id,
    itunesId: known.itunesId,
    link: fromFeed.link ?? known.link,
    title: fromFeed.title,
  );
}
