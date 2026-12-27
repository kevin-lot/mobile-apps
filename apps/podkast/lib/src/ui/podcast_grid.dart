import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';

import '../library/podcast_stats.dart';
import '../models/addresses.dart';
import '../models/podcast.dart';
import '../providers/feeds.dart';
import '../providers/state.dart';
import 'artwork.dart';
import 'motion.dart';
import 'podcast_colors.dart';
import 'podcast_tile_marks.dart';
import 'texts.dart';

/// Podcasts as artwork tiles, at least 4 a row (5 in landscape); the title is
/// in the tooltip. With [onMove], a long press lifts a tile to drag it.
class PodcastGrid extends StatefulWidget {
  const PodcastGrid({
    super.key,
    required this.tiles,
    this.onMove,
    this.physics,
  });

  final void Function(int from, int to)? onMove;
  final ScrollPhysics? physics;
  final List<PodcastTileData> tiles;

  @override
  State<PodcastGrid> createState() => _PodcastGridState();
}

/// One podcast in a [PodcastGrid].
class PodcastTileData {
  const PodcastTileData({
    required this.onTap,
    required this.podcast,
    this.onPhone = false,
  });

  /// It has files in the folder: a podcast of the folder, or one linked to
  /// it. The tile has the folder mark.
  final bool onPhone;

  final VoidCallback onTap;
  final Podcast podcast;
}

/// The tile under the finger during a drag: its artwork, raised.
class _LiftedTile extends StatelessWidget {
  const _LiftedTile({required this.podcast, required this.size});

  final Podcast podcast;
  final double size;

  @override
  Widget build(BuildContext context) => Transform.scale(
    scale: 1.08,
    child: Material(
      borderRadius: BorderRadius.circular(Artwork.radiusOf(size)),
      clipBehavior: .antiAlias,
      elevation: 8,
      child: Artwork(
        fallbackTitle: podcast.title,
        size: size,
        url: podcast.artworkUrl,
      ),
    ),
  );
}

class _PodcastGridState extends State<PodcastGrid> {
  static const _edge = 56.0;
  static const _maxColumns = 10;
  static const _minColumnsLandscape = 5;
  static const _minColumnsPortrait = 4;
  static const _padding = 12.0;
  static const _scrollStep = 12.0;
  static const _spacing = 12.0;
  static const _targetWidth = 110.0;

  final _grid = GlobalKey();
  final _scroll = ScrollController();

  /// One for each podcast: a new key would build the tile again.
  final _tooltips = <FeedUrl, GlobalKey<TooltipState>>{};

  var _columns = 1;
  var _tileWidth = 0.0;

  Timer? _autoScroll;

  /// The center of the lifted tile, on the screen.
  Offset? _dragAt;

  int? _from;
  int? _to;

  /// The tiles in the order of the screen: during a drag, the lifted tile is
  /// at its new place.
  List<int> get _order {
    final order = [for (var i = 0; i < widget.tiles.length; i++) i];
    if ((_from, _to) case (final int from, final int to)) {
      order.insert(to, order.removeAt(from));
    }
    return order;
  }

  @override
  Widget build(BuildContext context) {
    final minColumns = isLandscape(context)
        ? _minColumnsLandscape
        : _minColumnsPortrait;
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth - 2 * _padding;
        final columns = (available / _targetWidth).floor().clamp(
          minColumns,
          _maxColumns,
        );
        final tileWidth = (available - (columns - 1) * _spacing) / columns;
        _columns = columns;
        _tileWidth = tileWidth;
        final order = _order;
        final grid = GridView.builder(
          key: _grid,
          controller: _scroll,
          // The lifted tile keeps its state at its new place.
          findChildIndexCallback: (key) => switch (key) {
            ValueKey<FeedUrl>(:final value) => switch (order.indexWhere(
              (i) => widget.tiles[i].podcast.feedUrl == value,
            )) {
              // A podcast gone from the grid: no index, not -1.
              -1 => null,
              final place => place,
            },
            _ => null,
          },
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: _spacing,
            // The artwork, then the counts' line.
            mainAxisExtent: tileWidth + TileCounts.height,
            mainAxisSpacing: _spacing,
          ),
          itemBuilder: (context, place) => Entrance(
            key: ValueKey(widget.tiles[order[place]].podcast.feedUrl),
            index: place,
            child: _tile(order[place], place, tileWidth),
          ),
          itemCount: widget.tiles.length,
          padding: const EdgeInsets.all(_padding),
          physics: widget.physics,
        );
        return EntranceStagger(
          // The tiles come in a random order, and again when the app comes
          // back.
          replaysOnResume: true,
          shuffle: Random(),
          child: widget.onMove == null
              ? grid
              : DragTarget<int>(
                  builder: (context, _, _) => grid,
                  onAcceptWithDetails: (_) => _drop(),
                  onMove: (details) => _follow(
                    details.offset + Offset(tileWidth / 2, tileWidth / 2),
                  ),
                ),
        );
      },
    );
  }

  @override
  void didUpdateWidget(PodcastGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    // New tiles during a drag (a refresh): the places of the drag are wrong.
    List<FeedUrl> feeds(PodcastGrid grid) => [
      for (final tile in grid.tiles) tile.podcast.feedUrl,
    ];
    if (_from == null || listEquals(feeds(oldWidget), feeds(widget))) return;
    _stopScroll();
    _dragAt = null;
    _from = null;
    _to = null;
  }

  @override
  void dispose() {
    _autoScroll?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  /// Scrolls while the lifted tile is near the top or the bottom.
  void _autoScrollStep() {
    final box = _grid.currentContext?.findRenderObject() as RenderBox?;
    final at = _dragAt;
    if (box == null || at == null || !_scroll.hasClients) return _stopScroll();
    final y = box.globalToLocal(at).dy;
    final step = y < _edge
        ? -_scrollStep
        : y > box.size.height - _edge
        ? _scrollStep
        : 0.0;
    if (step == 0) return _stopScroll();
    final position = _scroll.position;
    final offset = (position.pixels + step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (offset == position.pixels) return _stopScroll();
    _scroll.jumpTo(offset);
    _place(at);
  }

  void _drop() {
    final (from, to) = (_from, _to);
    _end();
    if (from == null || to == null || from == to) return;
    widget.onMove?.call(from, to);
  }

  void _end() {
    _stopScroll();
    if (_from == null) return;
    setState(() {
      _dragAt = null;
      _from = null;
      _to = null;
    });
  }

  void _follow(Offset at) {
    // A drag that new tiles cancelled: nothing to place or to scroll.
    if (_from == null) return;
    _dragAt = at;
    _place(at);
    _autoScroll ??= Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _autoScrollStep(),
    );
  }

  /// Puts the lifted tile at the place under [at].
  void _place(Offset at) {
    final box = _grid.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || _from == null || !_scroll.hasClients) return;
    final local = box.globalToLocal(at);
    final x = local.dx - _padding;
    final y = local.dy + _scroll.offset - _padding;
    final column = (x / (_tileWidth + _spacing)).floor().clamp(0, _columns - 1);
    final row = max(
      0,
      (y / (_tileWidth + TileCounts.height + _spacing)).floor(),
    );
    final to = (row * _columns + column).clamp(0, widget.tiles.length - 1);
    if (to == _to) return;
    Tooltip.dismissAllToolTips();
    setState(() => _to = to);
  }

  void _start(int index) {
    unawaited(HapticFeedback.mediumImpact());
    setState(() {
      _from = index;
      _to = index;
    });
  }

  void _stopScroll() {
    _autoScroll?.cancel();
    _autoScroll = null;
  }

  Widget _tile(int index, int place, double size) {
    final data = widget.tiles[index];
    final onMove = widget.onMove;
    final tooltip = _tooltips.putIfAbsent(data.podcast.feedUrl, GlobalKey.new);
    final tile = _PodcastTile(
      data: data,
      lifted: index == _from,
      size: size,
      tooltip: onMove == null ? null : tooltip,
    );
    if (onMove == null) return tile;
    final last = widget.tiles.length - 1;
    return Semantics(
      customSemanticsActions: {
        if (place > 0)
          CustomSemanticsAction(label: context.texts.moveLeft): () =>
              onMove(index, index - 1),
        if (place < last)
          CustomSemanticsAction(label: context.texts.moveRight): () =>
              onMove(index, index + 1),
      },
      child: LongPressDraggable<int>(
        data: index,
        feedback: _LiftedTile(podcast: data.podcast, size: size),
        onDragStarted: () {
          tooltip.currentState?.ensureTooltipVisible();
          _start(index);
        },
        onDraggableCanceled: (_, _) => _end(),
        child: tile,
      ),
    );
  }
}

class _PodcastTile extends ConsumerWidget {
  const _PodcastTile({
    required this.data,
    required this.lifted,
    required this.size,
    required this.tooltip,
  });

  final PodcastTileData data;

  /// Its place during a drag: a shadow of the tile.
  final bool lifted;
  final double size;

  /// With a drag, the tooltip shows when the tile lifts, not on its own.
  final GlobalKey<TooltipState>? tooltip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final podcast = data.podcast;
    final radius = BorderRadius.circular(Artwork.radiusOf(size));
    final current = ref.watch(
      nowPlayingProvider.select(
        (now) => now?.podcast.feedUrl == podcast.feedUrl,
      ),
    );
    final playing =
        current &&
        ref.watch(playStateProvider.select((state) => state.isPlaying));
    final counts = ref.watch(
      listeningCountsProvider.select((all) => all.value?[podcast.feedUrl]),
    );
    final colors = podcastColors(context, ref, podcast);
    final local = data.onPhone || podcast.feedUrl.isFolder;
    final shown = Tooltip(
      key: tooltip,
      message: [
        podcast.title,
        if (local) context.texts.tileOnPhone,
        if (current) context.texts.tileNowPlaying,
        if (counts case ListeningCounts(
          :final fresh,
          :final started,
          :final unplayed,
        )) ...[
          if (fresh > 0) context.texts.freshCount(count: fresh),
          if (started > 0) context.texts.inProgressCount(count: started),
          context.texts.unplayedCount(count: unplayed),
        ],
      ].join(' · '),
      triggerMode: tooltip == null ? null : .manual,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: data.onTap,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Stack(
                children: [
                  ArtworkHero(
                    feedUrl: podcast.feedUrl,
                    child: Artwork(
                      fallbackTitle: podcast.title,
                      size: size,
                      url: podcast.artworkUrl,
                    ),
                  ),
                  if (local)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: LocalMark(colors: colors),
                    ),
                  if (counts?.fresh case final fresh? when fresh > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: NewBadge(colors: colors, count: fresh),
                    ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: NowPlayingMark(
                        colors: colors,
                        playing: playing,
                        radius: radius,
                        shown: current,
                        size: size,
                      ),
                    ),
                  ),
                ],
              ),
              TileCounts(colors: colors, counts: counts),
            ],
          ),
        ),
      ),
    );
    return lifted ? Opacity(opacity: 0.3, child: shown) : shown;
  }
}
