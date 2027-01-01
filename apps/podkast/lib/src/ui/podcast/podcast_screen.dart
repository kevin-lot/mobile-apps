/// A podcast’s page: header, then its episodes.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/content_message.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/list_divider.dart';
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
import '../formatting.dart';
import '../motion.dart';
import '../player/player_frame.dart';
import '../podcast_colors.dart';
import '../selection_scaffold.dart';
import '../texts.dart';
import 'episode_selection_bar.dart';
import 'episode_tile.dart';
import 'feed_sources.dart';
import 'podcast_header.dart';
import 'podcast_stats.dart';
import 'scroll_to_row.dart';

/// A podcast's details and episodes. Read only from Find podcasts, or online
/// with no subscription: no play, queue, download or selection.
class PodcastScreen extends ConsumerStatefulWidget {
  const PodcastScreen({
    super.key,
    required this.podcast,
    this.readOnly = false,
  });

  final Podcast podcast;
  final bool readOnly;

  @override
  ConsumerState<PodcastScreen> createState() {
    return _PodcastScreenState();
  }
}

/// The episodes of the page, or why there is none.
class _Episodes extends ConsumerWidget {
  const _Episodes({
    required this.failed,
    required this.hasEpisodes,
    required this.listed,
    required this.neverRead,
    required this.onRetry,
    required this.opening,
    required this.playedCount,
    required this.readOnly,
    required this.rowOf,
    required this.scroll,
  });

  final bool failed;

  /// Also the hidden ones.
  final bool hasEpisodes;

  final List<PodcastEpisode> listed;
  final bool neverRead;
  final VoidCallback onRetry;

  /// The page scrolls to it.
  final PodcastEpisode? opening;

  final int playedCount;
  final bool readOnly;
  final SelectableRow Function(EpisodeKey key) rowOf;
  final ScrollToRow scroll;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    if (neverRead && failed) {
      return SliverContentMessage(
        ContentMessage.failed(
          onRetry: onRetry,
          text: context.texts.episodesNotLoaded,
        ),
      );
    }
    // The loader shows the first refresh.
    if (neverRead) return const SliverToBoxAdapter();
    if (!hasEpisodes) {
      return SliverContentMessage(
        ContentMessage(
          icon: Icons.podcasts,
          text: context.texts.noEpisodes,
        ),
      );
    }
    if (listed.isEmpty) {
      return SliverContentMessage(
        ContentMessage(
          action: TextLink(
            context.texts.showPlayedCount(count: playedCount),
            onPressed: ref.read(hidePlayedProvider.notifier).toggle,
          ),
          icon: Icons.done_all,
          text: context.texts.everyEpisodePlayed,
        ),
      );
    }
    return SliverList.separated(
      itemBuilder: (_, i) {
        final item = listed[i];
        return Entrance(
          index: i,
          key: item.episode.guid == opening?.episode.guid ? scroll.rowKey : null,
          child: EpisodeTile(
            item: item,
            readOnly: readOnly,
            selection: readOnly ? null : rowOf(item.key),
          ),
        );
      },
      itemCount: listed.length,
      key: scroll.listKey,
      separatorBuilder: (_, _) => const ListDivider(),
    );
  }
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
          Icon(
            Icons.cloud_off,
            color: colors.onSecondaryContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.texts.offlineBanner(date: context.texts.formatDate(savedAt)),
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

  FeedRefresh get _refresher {
    return ref.read(feedRefreshProvider(widget.podcast).notifier);
  }

  @override
  Widget build(BuildContext context) {
    final feedValue = ref.watch(podcastFeedProvider(widget.podcast));
    final refreshFailed = ref.watch(feedRefreshProvider(widget.podcast))?.hasError ?? false;
    final feed = feedValue.value;
    final podcast = _merge(
      fromFeed: feed?.podcast,
      known: widget.podcast,
    );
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
    final local = widget.podcast.feedUrl.isFolder;
    final subscribed = ref.watch(
      isSubscribedProvider(
        widget.podcast.feedUrl,
      ),
    );
    final readOnly = widget.readOnly || !local && !subscribed;
    final listed = [for (final episode in items) PodcastEpisode(podcast, episode)];
    if (!_opened && items.isNotEmpty) {
      _opened = true;
      final index = items.indexWhere((e) => e.guid == _opening?.episode.guid);
      if (index >= 0) _scrollTo(count: items.length, index: index);
    }
    // The colours of the podcast's tile.
    final look = widget.podcast.artworkUrl == null ? podcast : widget.podcast;
    // A subscription is stored before its first read, a folder after it.
    final neverRead = feed == null || !local && feed.cachedAt == null && all.isEmpty;
    // The files of its folder that are no episode of the feed: renamed, or
    // gone from it. They keep the show of the folder.
    final folder = ref.watch(localFolderProvider);
    final others = switch (folder.linkedFolders[podcast.feedUrl]) {
      final linked? when !local && !readOnly && feed != null => [
        for (final PodcastFeed(podcast: show) in folder.shows ?? const [])
          if (show.feedUrl == linked.feed)
            for (final file in ref.read(localLibraryProvider).otherFiles(podcast.feedUrl, all))
              PodcastEpisode(show, file),
      ],
      _ => const <PodcastEpisode>[],
    };

    return PlayerFrame(
      builder: (context, bottomBar) => SelectionScaffold(
        body: (rowOf) => SpinningRefresh(
          mark: Artwork(
            fallbackTitle: podcast.title,
            size: SpinningRefresh.size,
            url: podcast.artworkUrl,
          ),
          onRefresh: _refresher.refresh,
          refreshing: neverRead && !failed,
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
                    SliverToBoxAdapter(child: PodcastHeader(podcast: podcast)),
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
                          readOnly: readOnly,
                        ),
                      ),
                    if (feed?.cachedAt case final savedAt? when refreshFailed && !local)
                      SliverToBoxAdapter(child: _OfflineBanner(savedAt: savedAt)),
                    if (readOnly)
                      SliverToBoxAdapter(
                        child: _ReadOnlyHint(
                          widget.readOnly ? context.texts.readOnlyHint : context.texts.readOnlyUnsubscribedHint,
                        ),
                      ),
                    _Episodes(
                      failed: failed,
                      hasEpisodes: all.isNotEmpty,
                      listed: listed,
                      neverRead: neverRead,
                      onRetry: _retry,
                      opening: _opening,
                      playedCount: playedCount,
                      readOnly: readOnly,
                      rowOf: rowOf,
                      scroll: _scroll,
                    ),
                    if (others.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: SectionHeading(
                          context.texts.otherFiles,
                        ),
                      ),
                      SliverList.separated(
                        itemBuilder: (_, i) => EpisodeTile(item: others[i], readOnly: false),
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
        bottomBar: bottomBar,
        listed: [
          if (!readOnly)
            for (final item in listed) item.key,
        ],
        selectionBar: ({required onEnd, required selection}) => EpisodeSelectionBar(
          listed: listed,
          onEnd: onEnd,
          selection: selection,
        ),
        titleBar: AppBar(title: Text(widget.podcast.title)),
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
    _markSeen = url.isFolder ? () async {} : () => feeds.markSeen(url);
    // Stale (or never read): read the feed again, in the background. After
    // the first frame: a provider can't change while widgets build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refresher.refresh(force: false);
      unawaited(_markSeen());
    });
  }

  /// After a failure with nothing to show: watch again, and refresh.
  void _retry() {
    ref.invalidate(podcastFeedProvider(widget.podcast));
    _refresher.refresh();
  }

  /// After the frame: the list must be laid out.
  void _scrollTo({
    required int count,
    required int index,
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_scroll.show(context, count: count, index: index));
    });
  }
}

/// In a read-only page: how to act on the episodes.
class _ReadOnlyHint extends StatelessWidget {
  const _ReadOnlyHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(screenMargin, 0, screenMargin, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

/// The feed's details, completed with what the directory knew (artwork,
/// Podcast Index id) when the feed lacks them.
Podcast _merge({
  required Podcast? fromFeed,
  required Podcast known,
}) {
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
