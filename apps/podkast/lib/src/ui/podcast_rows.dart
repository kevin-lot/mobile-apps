/// The podcasts of the library, one row for each category: see [PodcastRows].
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/layout.dart';

import '../library/podcast_stats.dart';
import '../models/addresses.dart';
import '../models/category.dart';
import '../models/podcast.dart';
import '../providers/feeds.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'category_heading.dart';
import 'drop_zone.dart';
import 'edge_fade.dart';
import 'motion.dart';
import 'podcast_tile.dart';
import 'podcast_tile_marks.dart';
import 'texts.dart';

/// The categories, each a row of artworks. A long press lifts a podcast or a
/// category, to move it: design/podkast/feature/categories.md.
class PodcastRows extends ConsumerStatefulWidget {
  const PodcastRows({
    super.key,
    required this.onOpen,
    required this.onPhone,
    required this.sections,
  });

  final ValueChanged<Podcast> onOpen;

  /// The podcasts with files in the folder: their tile has the folder mark.
  final Set<FeedUrl> onPhone;

  final List<PodcastSection> sections;

  @override
  ConsumerState<PodcastRows> createState() {
    return _PodcastRowsState();
  }
}

/// The podcasts to show in a category.
@immutable
class PodcastSection {
  const PodcastSection({
    required this.category,
    required this.podcasts,
  });

  /// Null: the podcasts with no category, always the last section.
  final PodcastCategory? category;

  final List<Podcast> podcasts;

  @override
  int get hashCode {
    return Object.hash(category, Object.hashAll(podcasts));
  }

  CategoryId? get id {
    return category?.id;
  }

  PodcastSection withPodcasts(List<Podcast> podcasts) {
    return PodcastSection(category: category, podcasts: podcasts);
  }

  @override
  bool operator ==(Object other) {
    return other is PodcastSection && other.category == category && listEquals(other.podcasts, podcasts);
  }
}

/// What the finger moves.
sealed class _Lifted {
  const _Lifted();
}

/// What the rows ask for: a drag, or a change of the order.
abstract interface class _RowActions {
  /// Makes a category with [podcast], then the user names it.
  Future<void> addCategory(Podcast podcast);

  /// Asks the user first.
  Future<void> deleteCategory(PodcastCategory category);

  void endDrag();

  void moveCategory(
    PodcastCategory category, {
    required PodcastSection? before,
  });

  void movePodcast(
    Podcast podcast, {
    required Podcast? before,
    required CategoryId? category,
  });

  /// The user types a new name.
  void nameCategory(PodcastCategory category);

  /// Null: the name stays.
  void renameCategory(
    PodcastCategory category,
    CategoryName? name,
  );

  void startDrag(_Lifted lifted);

  /// The same key in each place: a new one would build the tile again.
  GlobalKey<TooltipState> tooltipOf(Podcast podcast);
}

final class _LiftedCategory extends _Lifted {
  const _LiftedCategory(this.category);

  final PodcastCategory category;
}

final class _LiftedPodcast extends _Lifted {
  const _LiftedPodcast(this.podcast);

  final Podcast podcast;
}

/// Where a lifted podcast or category makes a category, or removes it: over
/// the player at the bottom, under the thumb.
class _DropTarget extends StatelessWidget {
  const _DropTarget({
    required this.onDrop,
    required this.zone,
  });

  final VoidCallback onDrop;

  final DropZone Function({required bool lit}) zone;

  @override
  Widget build(BuildContext context) {
    return DragTarget<_Lifted>(
      builder: (_, candidates, _) => zone(lit: candidates.isNotEmpty),
      onAcceptWithDetails: (_) => onDrop(),
    );
  }
}

/// The name and the counts of a section. A long press lifts its category, and a
/// tap renames it.
class _Heading extends StatelessWidget {
  const _Heading({
    required this.actions,
    required this.counts,
    required this.naming,
    required this.section,
    required this.sections,
  });

  final _RowActions actions;
  final ListeningCounts counts;

  /// The category that the user names.
  final CategoryId? naming;

  final PodcastSection section;

  /// All of them, as before a drag.
  final List<PodcastSection> sections;

  @override
  Widget build(BuildContext context) {
    final category = section.category;
    if (category == null) {
      return CategoryHeading(
        counts: counts,
        name: context.texts.noCategory,
      );
    }
    if (category.id == naming) {
      return CategoryHeading(
        counts: counts,
        name: category.name.value,
        onRename: (name) => actions.renameCategory(category, name),
      );
    }
    final categories = [
      for (final section in sections) ?section.category,
    ];
    final place = categories.indexOf(category);
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: context.texts.renameCategory): () => actions.nameCategory(category),
        if (place > 0)
          CustomSemanticsAction(label: context.texts.moveUp): () => actions.moveCategory(
            category,
            before: sections[place - 1],
          ),
        if (place < categories.length - 1)
          CustomSemanticsAction(label: context.texts.moveDown): () => actions.moveCategory(
            category,
            before: sections.elementAtOrNull(place + 2),
          ),
        CustomSemanticsAction(label: context.texts.deleteCategory): () => unawaited(actions.deleteCategory(category)),
      },
      child: LongPressDraggable<_Lifted>(
        data: _LiftedCategory(category),
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: LiftedCategoryTitle(category.name.value),
        onDraggableCanceled: (_, _) => actions.endDrag(),
        onDragStarted: () => actions.startDrag(_LiftedCategory(category)),
        child: CategoryHeading(
          counts: counts,
          name: category.name.value,
          onTap: () => actions.nameCategory(category),
        ),
      ),
    );
  }
}

/// The size of the tiles for a width: a part of the next one always shows, so
/// the user sees that the row scrolls.
@immutable
class _Measures {
  const _Measures({
    required this.columns,
    required this.tile,
  });

  factory _Measures.of(
    double width, {
    required bool landscape,
  }) {
    final columns = (width / _target).floor().clamp(landscape ? 5 : 4, 10);
    return _Measures(
      columns: columns,
      tile: (width - padding - columns * spacing) / (columns + _next),
    );
  }

  static const lineSpacing = 8.0;
  static const padding = CategoryHeading.padding;

  /// Over each category but the first one: its name goes with its podcasts.
  static const sectionSpacing = lineSpacing;

  static const spacing = 12.0;

  /// The part of the next tile that shows.
  static const _next = 0.4;

  static const _target = 110.0;

  /// The tiles that a line shows in full.
  final int columns;

  final double tile;

  /// The artwork, then the line of the counts.
  double get line {
    return tile + TileCounts.height;
  }

  double heightOf(int lines) {
    return lines * line + (lines - 1) * lineSpacing;
  }
}

/// The podcast at [place] of a section. A long press lifts it.
class _MovableTile extends StatelessWidget {
  const _MovableTile({
    required this.actions,
    required this.lifted,
    required this.place,
    required this.rows,
    required this.section,
    required this.size,
  });

  final _RowActions actions;
  final _Lifted? lifted;
  final int place;
  final PodcastRows rows;
  final PodcastSection section;
  final double size;

  @override
  Widget build(BuildContext context) {
    final podcasts = section.podcasts;
    final podcast = podcasts[place];
    final tooltip = actions.tooltipOf(podcast);
    return Semantics(
      customSemanticsActions: {
        if (place > 0)
          CustomSemanticsAction(label: context.texts.moveLeft): () => actions.movePodcast(
            podcast,
            before: podcasts[place - 1],
            category: section.id,
          ),
        if (place < podcasts.length - 1)
          CustomSemanticsAction(label: context.texts.moveRight): () => actions.movePodcast(
            podcast,
            before: podcasts.elementAtOrNull(place + 2),
            category: section.id,
          ),
        for (final PodcastSection(:category, :id) in rows.sections)
          if (category != null && id != section.id)
            CustomSemanticsAction(label: context.texts.moveToCategory(name: category.name.value)): () =>
                actions.movePodcast(podcast, before: null, category: id),
        if (section.category != null)
          CustomSemanticsAction(label: context.texts.moveToCategory(name: context.texts.noCategory)): () =>
              actions.movePodcast(podcast, before: null, category: null),
        CustomSemanticsAction(label: context.texts.moveToNewCategory): () => unawaited(actions.addCategory(podcast)),
      },
      child: LongPressDraggable<_Lifted>(
        data: _LiftedPodcast(podcast),
        feedback: LiftedArtwork(
          size: size,
          title: podcast.title,
          url: podcast.artworkUrl,
        ),
        onDraggableCanceled: (_, _) => actions.endDrag(),
        onDragStarted: () {
          tooltip.currentState?.ensureTooltipVisible();
          actions.startDrag(_LiftedPodcast(podcast));
        },
        child: PodcastTile(
          lifted: switch (lifted) {
            _LiftedPodcast(podcast: final lifted) => lifted == podcast,
            _ => false,
          },
          onPhone: rows.onPhone.contains(podcast.feedUrl),
          onTap: () => rows.onOpen(podcast),
          podcast: podcast,
          size: size,
          tooltip: tooltip,
        ),
      ),
    );
  }
}

class _PodcastRowsState extends ConsumerState<PodcastRows> implements _RowActions {
  /// A lifted tile this near an edge scrolls to this side.
  static const _edge = 48.0;

  static const _scrollStep = 8.0;

  final _list = GlobalKey();
  final _scroll = ScrollController();

  final _rows = <CategoryId?, _Row>{};

  /// One for each podcast: a new key would build the tile again.
  final _tooltips = <FeedUrl, GlobalKey<TooltipState>>{};

  final _zone = OverlayPortalController();
  var _measures = const _Measures(columns: 4, tile: 68);

  /// The place of the zone in the overlay.
  Rect _zoneAt = .zero;

  Timer? _autoScroll;

  /// The center of the lifted podcast, or the finger on a category.
  Offset? _dragAt;

  _Lifted? _lifted;

  /// During a drag, the sections with what the finger moves at its new place.
  List<PodcastSection>? _moved;

  /// The category that the user names.
  CategoryId? _naming;

  List<PodcastSection> get _shown {
    return _moved ?? widget.sections;
  }

  @override
  Future<void> addCategory(Podcast podcast) async {
    final id = await ref
        .read(libraryOrderProvider)
        .addCategory(
          CategoryName(context.texts.newCategory),
          podcast.feedUrl,
        );
    if (mounted) setState(() => _naming = id);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _measures = .of(
          constraints.maxWidth,
          landscape: isLandscape(context),
        );
        final counts = ref.watch(listeningCountsProvider).value ?? const {};
        final lines = ref.watch(categoryLinesProvider);
        return OverlayPortal(
          controller: _zone,
          overlayChildBuilder: (_) => _Zone(
            actions: this,
            at: _zoneAt,
            lifted: _lifted,
          ),
          child: EntranceStagger(
            // The tiles come in a random order.
            shuffle: Random(),
            child: DragTarget<_Lifted>(
              builder: (context, _, _) => SizedBox.expand(
                // The place under the rows takes a drop too.
                child: SingleChildScrollView(
                  controller: _scroll,
                  key: _list,
                  padding: const .only(bottom: _Measures.padding),
                  // Pull-to-refresh needs it scrollable even when it fits.
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: .stretch,
                    spacing: _Measures.sectionSpacing,
                    children: [
                      for (final (i, section) in _shown.indexed)
                        _SectionRow(
                          actions: this,
                          counts: counts,
                          first: _countBefore(i),
                          key: _rowOf(section.id).section,
                          lifted: _lifted,
                          measures: _measures,
                          naming: _naming,
                          row: _rowFor(section, lines),
                          rows: widget,
                          section: section,
                        ),
                    ],
                  ),
                ),
              ),
              onAcceptWithDetails: (_) => _drop(),
              onLeave: (_) {
                _stopScroll();
                // If not, the title stays over the name of a new category.
                Tooltip.dismissAllToolTips();
              },
              onMove: (details) => _follow(details.offset),
            ),
          ),
        );
      },
    );
  }

  @override
  Future<void> deleteCategory(PodcastCategory category) async {
    final order = ref.read(libraryOrderProvider);
    final sure = await confirm(
      context,
      action: context.texts.delete,
      text: context.texts.deleteCategoryText,
      title: context.texts.deleteCategoryQuestion(name: category.name.value),
    );
    if (sure) await order.deleteCategory(category.id);
  }

  @override
  void didUpdateWidget(PodcastRows oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ids = {for (final section in widget.sections) section.id};
    _rows.removeWhere((id, row) {
      final gone = id != null && !ids.contains(id);
      if (gone) row.scroll.dispose();
      return gone;
    });
    // New podcasts during a drag (a refresh): the places of the drag are wrong.
    if (!listEquals(oldWidget.sections, widget.sections)) _forgetDrag();
  }

  @override
  void dispose() {
    _autoScroll?.cancel();
    _scroll.dispose();
    for (final row in _rows.values) {
      row.scroll.dispose();
    }
    super.dispose();
  }

  @override
  void endDrag() {
    if (!mounted || _lifted == null) return;
    setState(_forgetDrag);
  }

  @override
  void moveCategory(
    PodcastCategory category, {
    required PodcastSection? before,
  }) {
    unawaited(ref.read(libraryOrderProvider).moveCategory(category.id, before: before?.id));
  }

  @override
  void movePodcast(
    Podcast podcast, {
    required Podcast? before,
    required CategoryId? category,
  }) {
    unawaited(
      ref
          .read(libraryOrderProvider)
          .movePodcast(
            podcast.feedUrl,
            before: before?.feedUrl,
            category: category,
          ),
    );
  }

  @override
  void nameCategory(PodcastCategory category) {
    setState(() => _naming = category.id);
  }

  @override
  void renameCategory(
    PodcastCategory category,
    CategoryName? name,
  ) {
    setState(() => _naming = null);
    if (name == null || name == category.name) return;
    unawaited(ref.read(libraryOrderProvider).renameCategory(category.id, name));
  }

  @override
  void startDrag(_Lifted lifted) {
    final overlay = Overlay.of(context).context.findRenderObject();
    final box = context.findRenderObject();
    if (overlay is! RenderBox || box is! RenderBox) return;
    unawaited(HapticFeedback.mediumImpact());
    final at = box.localToGlobal(.zero, ancestor: overlay) & box.size;
    final height = overlay.size.height;
    final bar = bottomBarHeight + MediaQuery.viewPaddingOf(context).bottom;
    _zoneAt = .fromLTRB(
      at.left,
      min(at.bottom, height - bar),
      at.right,
      height,
    );
    setState(() {
      _lifted = lifted;
      _moved = [
        ...widget.sections,
        // Each podcast can go out of its category.
        if (lifted is _LiftedPodcast && widget.sections.last.category != null)
          const PodcastSection(category: null, podcasts: []),
      ];
      _naming = null;
    });
    _zone.show();
  }

  @override
  GlobalKey<TooltipState> tooltipOf(Podcast podcast) {
    return _tooltips.putIfAbsent(podcast.feedUrl, GlobalKey.new);
  }

  /// Scrolls while the lifted podcast or category is near an edge: the list up
  /// and down, and the row under the finger to the sides.
  void _autoScrollStep() {
    final at = _dragAt;
    final list = _list.currentContext?.findRenderObject() as RenderBox?;
    if (at == null || list == null) return _stopScroll();
    final row = _lifted is _LiftedPodcast ? _rowAt(at.dy) : null;
    final place = list.globalToLocal(at);
    // On its side, the zone covers the bottom of the list.
    final bottom = min(
      list.size.height,
      list.globalToLocal(_zoneAt.topLeft).dy,
    );
    final moved = [
      _scrollNear(
        at: place.dy,
        length: bottom,
        scroll: _scroll,
      ),
      if (row != null)
        _scrollNear(
          at: place.dx,
          length: list.size.width,
          scroll: row.scroll,
        ),
    ];
    if (!moved.contains(true)) return _stopScroll();
    _place(at);
  }

  /// How many podcasts are in the sections before the one at [place].
  int _countBefore(int place) {
    return _shown
        .take(place)
        .fold(
          0,
          (count, section) => count + section.podcasts.length,
        );
  }

  void _drop() {
    final (lifted, moved) = (_lifted, _moved);
    endDrag();
    if (moved == null || listEquals(moved, widget.sections)) return;
    switch (lifted) {
      case _LiftedCategory(:final category):
        final at = moved.indexWhere((section) => section.id == category.id);
        moveCategory(
          category,
          before: moved.elementAtOrNull(at + 1),
        );
      case _LiftedPodcast(:final podcast):
        final section = moved.firstWhere((s) => s.podcasts.contains(podcast));
        final at = section.podcasts.indexOf(podcast);
        movePodcast(
          podcast,
          before: section.podcasts.elementAtOrNull(at + 1),
          category: section.id,
        );
      case null:
        return;
    }
  }

  void _follow(Offset offset) {
    // A drag that new podcasts cancelled: nothing to place or to scroll.
    if (_lifted == null) return;
    final half = _lifted is _LiftedPodcast ? _measures.tile / 2 : 0.0;
    final at = offset + Offset(half, half);
    _dragAt = at;
    _place(at);
    _autoScroll ??= Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _autoScrollStep(),
    );
  }

  void _forgetDrag() {
    _stopScroll();
    _lifted = null;
    _moved = null;
    // An overlay cannot close during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _lifted == null && _zone.isShowing) _zone.hide();
    });
  }

  /// Puts what the finger moves at the place under [at].
  void _place(Offset at) {
    final moved = switch (_lifted) {
      _LiftedCategory(:final category) => _withCategoryAt(category, at.dy),
      _LiftedPodcast(:final podcast) => _withPodcastAt(podcast, at),
      null => null,
    };
    if (moved == null || listEquals(moved, _moved)) return;
    Tooltip.dismissAllToolTips();
    setState(() => _moved = moved);
  }

  /// The row of the section at the height [y] of the screen: the nearest one.
  _Row? _rowAt(double y) {
    _Row? last;
    for (final section in _shown) {
      final row = _rowOf(section.id);
      final box = row.section.currentContext?.findRenderObject() as RenderBox?;
      if (box == null) continue;
      last = row;
      if (y < box.localToGlobal(Offset(0, box.size.height)).dy) return row;
    }
    return last;
  }

  /// The row of [section], with its [lines]. During a drag, they stay: the rows
  /// must not move under the finger.
  _Row _rowFor(
    PodcastSection section,
    CategoryLines lines,
  ) {
    final row = _rowOf(section.id);
    if (_lifted == null) {
      row.lines = section.podcasts.length > _measures.columns ? lines.count : 1;
    }
    return row;
  }

  _Row _rowOf(CategoryId? id) {
    return _rows.putIfAbsent(id, _Row.new);
  }

  /// Whether [scroll] moved: [at] is near one of its edges, 0 and [length].
  bool _scrollNear({
    required double at,
    required double length,
    required ScrollController scroll,
  }) {
    if (!scroll.hasClients) return false;
    final step = switch (at) {
      < _edge => -_scrollStep,
      _ when at > length - _edge => _scrollStep,
      _ => 0.0,
    };
    final position = scroll.position;
    final offset = (position.pixels + step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (offset == position.pixels) return false;
    scroll.jumpTo(offset);
    return true;
  }

  void _stopScroll() {
    _autoScroll?.cancel();
    _autoScroll = null;
  }

  /// The sections with [category] before or after the one at the height [y].
  List<PodcastSection>? _withCategoryAt(
    PodcastCategory category,
    double y,
  ) {
    final over = _rowAt(y);
    final box = over?.section.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || identical(over, _rowOf(category.id))) return null;
    final others = [
      for (final section in _shown)
        if (section.id != category.id) section,
    ];
    final at = others.indexWhere((s) => identical(_rowOf(s.id), over));
    final after = box.globalToLocal(Offset(0, y)).dy > box.size.height / 2;
    // Never after the podcasts with no category.
    final place = after && others[at].category != null ? at + 1 : at;
    return [
      ...others.take(place),
      ..._shown.where((section) => section.id == category.id),
      ...others.skip(place),
    ];
  }

  /// The sections with [podcast] at the place under [at].
  List<PodcastSection>? _withPodcastAt(
    Podcast podcast,
    Offset at,
  ) {
    final row = _rowAt(at.dy);
    final box = row?.grid.currentContext?.findRenderObject() as RenderBox?;
    if (row == null || box == null || !row.scroll.hasClients) return null;
    final local = box.globalToLocal(at);
    final x = local.dx + row.scroll.offset - _Measures.padding;
    final step = _measures.tile + _Measures.spacing;
    final column = max(0, (x + _Measures.spacing / 2) ~/ step);
    final line = (local.dy ~/ (_measures.line + _Measures.lineSpacing)).clamp(0, row.lines - 1);
    return [
      for (final section in _shown)
        section.withPodcasts(
          _withPodcast(
            section.podcasts,
            podcast,
            identical(_rowOf(section.id), row) ? column * row.lines + line : null,
          ),
        ),
    ];
  }
}

/// The row of a section on the screen.
class _Row {
  final grid = GlobalKey();
  final scroll = ScrollController();
  final section = GlobalKey();

  /// Its lines of podcasts.
  var lines = 1;
}

/// A section: its heading, then its podcasts, which scroll to the side.
class _SectionRow extends StatelessWidget {
  const _SectionRow({
    super.key,
    required this.actions,
    required this.counts,
    required this.first,
    required this.lifted,
    required this.measures,
    required this.naming,
    required this.row,
    required this.rows,
    required this.section,
  });

  final _RowActions actions;
  final Map<FeedUrl, ListeningCounts> counts;

  /// How many podcasts are in the sections before.
  final int first;

  final _Lifted? lifted;
  final _Measures measures;

  /// The category that the user names.
  final CategoryId? naming;

  final _Row row;
  final PodcastRows rows;
  final PodcastSection section;

  @override
  Widget build(BuildContext context) {
    final podcasts = section.podcasts;
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        _Heading(
          actions: actions,
          counts: _sum(podcasts, counts),
          naming: naming,
          section: section,
          sections: rows.sections,
        ),
        SizedBox(
          height: measures.heightOf(row.lines),
          key: row.grid,
          child: EdgeFade(
            child: GridView.builder(
              controller: row.scroll,
              findChildIndexCallback: (key) => switch (key) {
                ValueKey<FeedUrl>(:final value) => switch (podcasts.indexWhere((podcast) => podcast.feedUrl == value)) {
                  // A podcast gone from the row: no index, not -1.
                  -1 => null,
                  final place => place,
                },
                _ => null,
              },
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: row.lines,
                crossAxisSpacing: _Measures.lineSpacing,
                mainAxisExtent: measures.tile,
                mainAxisSpacing: _Measures.spacing,
              ),
              itemBuilder: (context, place) => Entrance(
                index: first + place,
                key: ValueKey(podcasts[place].feedUrl),
                child: _MovableTile(
                  actions: actions,
                  lifted: lifted,
                  place: place,
                  rows: rows,
                  section: section,
                  size: measures.tile,
                ),
              ),
              itemCount: podcasts.length,
              padding: const .symmetric(horizontal: _Measures.padding),
              scrollDirection: .horizontal,
            ),
          ),
        ),
      ],
    );
  }
}

/// The zone over the player, for what the finger moves.
class _Zone extends StatelessWidget {
  const _Zone({
    required this.actions,
    required this.at,
    required this.lifted,
  });

  final _RowActions actions;

  /// Its place in the overlay.
  final Rect at;

  final _Lifted? lifted;

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      rect: at,
      child: switch (lifted) {
        _LiftedCategory(:final category) => _DropTarget(
          onDrop: () {
            actions.endDrag();
            unawaited(actions.deleteCategory(category));
          },
          zone: DropZone.deleteCategory,
        ),
        _LiftedPodcast(:final podcast) => _DropTarget(
          onDrop: () {
            actions.endDrag();
            unawaited(actions.addCategory(podcast));
          },
          zone: DropZone.newCategory,
        ),
        null => const SizedBox.shrink(),
      },
    );
  }
}

ListeningCounts _sum(
  List<Podcast> podcasts,
  Map<FeedUrl, ListeningCounts> counts,
) {
  final all = [for (final podcast in podcasts) ?counts[podcast.feedUrl]];
  return ListeningCounts(
    fresh: all.fold(0, (sum, counts) => sum + counts.fresh),
    started: all.fold(0, (sum, counts) => sum + counts.started),
    unplayed: all.fold(
      0,
      (sum, counts) => sum + counts.unplayed,
    ),
  );
}

/// [podcasts] with [podcast] at [place], or without it when null.
List<Podcast> _withPodcast(
  List<Podcast> podcasts,
  Podcast podcast,
  int? place,
) {
  final others = [
    for (final other in podcasts)
      if (other.feedUrl != podcast.feedUrl) other,
  ];
  return [
    ...others.take(place ?? others.length),
    if (place != null) podcast,
    ...others.skip(place ?? others.length),
  ];
}
