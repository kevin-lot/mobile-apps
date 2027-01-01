/// The animations of the tips on the lists of episodes and on the player.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/spinning_refresh.dart';
import 'package:shared_ui/tip_parts.dart';
import 'package:shared_ui/tips_page.dart';

import '../../models/byte_size.dart';
import '../../models/podcast_episode.dart';
import '../../playback/podcast_sound.dart';
import '../app_logo.dart';
import '../artwork.dart';
import '../category_heading.dart';
import '../episode_row.dart';
import '../formatting.dart';
import '../player/action_icons.dart';
import '../player/player_actions.dart';
import '../podcast/episode_tile.dart';
import '../podcast_tile_marks.dart';
import '../podcasts_bar.dart';
import '../selection_bar.dart';
import '../selection_scaffold.dart';
import '../texts.dart';
import 'tip_samples.dart';

/// A long press on a button shows its name.
class ButtonNameTip extends StatelessWidget {
  const ButtonNameTip(
    this.time, {
    super.key,
  });

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final colors = ColorScheme.of(context);
    final PodcastEpisode(:episode, :podcast) = texts.sampleEpisodes.first;
    const button = Offset(135, 340);
    return Stack(
      children: [
        Positioned(
          left: 100,
          top: 24,
          child: Artwork(
            fallbackTitle: podcast.title,
            size: 160,
            url: null,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 204,
          child: Text(
            episode.title,
            style: TextTheme.of(context).titleMedium,
            textAlign: .center,
          ),
        ),
        for (final (place, action) in [
          LabelledIcon(
            icon: const SpeedIcon(speed: PlaybackSpeed.normal),
            label: texts.speed,
          ),
          LabelledIcon(
            icon: const Icon(Icons.bedtime_outlined),
            label: texts.sleep,
          ),
          LabelledIcon(
            icon: const Icon(Icons.cast),
            label: texts.cast,
          ),
          LabelledIcon(
            icon: const QueueIcon(running: false),
            label: texts.upNext,
          ),
        ].indexed)
          Positioned(
            left: 90.0 * place,
            top: 306,
            width: 90,
            child: Center(child: action),
          ),
        Positioned(
          left: button.dx - 90,
          top: 250,
          width: 180,
          child: Opacity(
            opacity: time.visible(from: 1.5, to: 3.6),
            child: Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: .circular(4),
                  color: colors.inverseSurface,
                ),
                child: Padding(
                  padding: const .symmetric(horizontal: 12, vertical: 6),
                  child: Text(
                    texts.sleepTimer,
                    style: TextStyle(color: colors.onInverseSurface),
                  ),
                ),
              ),
            ),
          ),
        ),
        TipFinger(
          at: button,
          down: time.visible(from: 0.5, to: 3.4),
          hold: time.progress(from: 0.8, to: 1.5),
        ),
      ],
    );
  }
}

/// An episode of the queue moves up, then another one goes away.
class QueueTip extends StatelessWidget {
  const QueueTip(
    this.time, {
    super.key,
  });

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final queue = context.texts.sampleQueue;
    final dragged = time.progress(from: 1.7, to: 2.5);
    final swiped = time.progress(from: 4.2, to: 4.9);
    final folded = time.progress(from: 4.9, to: 5.2);
    return Stack(
      children: [
        TipRow(
          place: dragged,
          child: EpisodeRow(item: queue.first),
        ),
        TipRow(
          place: 3 - folded,
          child: EpisodeRow(item: queue[3]),
        ),
        TipRow(
          place: 4 - folded,
          child: EpisodeRow(item: queue[4]),
        ),
        if (swiped < 1)
          TipSwipedRow(
            place: 1 + dragged,
            swiped: swiped,
            child: EpisodeRow(item: queue[1]),
          ),
        TipRow(
          lifted: time.isBetween(from: 1.5, to: 2.8),
          place: 2 - 2 * dragged,
          child: EpisodeRow(item: queue[2]),
        ),
        TipBar(
          child: AppBar(
            automaticallyImplyLeading: false,
            title: Text(context.texts.upNext),
          ),
        ),
        if (time.seconds < 3.2)
          TipFinger(
            at: Offset(250, TipRow.middleOf(2 - 2 * dragged)),
            down: time.visible(from: 0.5, to: 3),
            hold: time.hold(from: 0.8),
          )
        else
          TipFinger(
            at: Offset(80 + 240 * swiped, TipRow.middleOf(2)),
            down: time.visible(from: 3.6, to: 5),
          ),
      ],
    );
  }
}

/// A pull brings the logo down, and new episodes come: on the podcasts, and on
/// the page of a podcast.
class RefreshTip extends StatelessWidget {
  const RefreshTip(
    this.time, {
    super.key,
  });

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: TipFrame(
            child: _PodcastsRefresh(time),
          ),
        ),
        Expanded(
          child: TipFrame(
            child: _PageRefresh(time),
          ),
        ),
      ],
    );
  }
}

/// A long press selects an episode, a tap selects another one, then a second
/// long press selects up to there.
class SelectTip extends StatelessWidget {
  const SelectTip(
    this.time, {
    super.key,
  });

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final seconds = time.seconds;
    final episodes = context.texts.sampleEpisodes;
    final selected = {
      if (seconds >= 1.6) 0,
      if (seconds >= 3) 2,
      if (seconds >= 5) ...[3, 4],
    };
    return Stack(
      children: [
        for (final (place, item) in episodes.indexed)
          TipRow(
            place: place.toDouble(),
            child: EpisodeTile(
              item: item,
              readOnly: true,
              selection: _selectable(place, selected: selected),
            ),
          ),
        TipBar(
          child: selected.isEmpty
              ? AppBar(
                  automaticallyImplyLeading: false,
                  title: Text(episodes.first.podcast.title),
                )
              : SelectionBar(
                  actions: const [],
                  count: selected.length,
                  onEnd: _nothing,
                ),
        ),
        TipFinger(
          at: Offset(
            250,
            TipRow.middleOf(2 * time.progress(from: 2.1, to: 2.7) + 1.8 * time.progress(from: 3.5, to: 4)),
          ),
          down: time.visible(from: 0.6, to: 2.1) + time.visible(from: 2.6, to: 3.4) + time.visible(from: 3.9, to: 5.6),
          hold: time.hold(from: 0.9) + time.hold(from: 4.3),
        ),
      ],
    );
  }
}

/// The selection of [SelectTip], the bin deletes the episodes, and "Undo"
/// brings them back. Then a swipe deletes one.
class StorageTip extends StatelessWidget {
  const StorageTip(
    this.time, {
    super.key,
  });

  static const _bin = Offset(336, TipBar.height / 2);
  static const _undo = Offset(310, 370);

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final seconds = time.seconds;
    final selected = {
      if (time.isBetween(from: 1.4, to: 5.9)) 0,
      if (time.isBetween(from: 2.7, to: 5.9)) 2,
      if (time.isBetween(from: 4.6, to: 5.9)) ...[3, 4],
    };
    final binned = time.progress(from: 5.9, to: 6.2) - time.progress(from: 7.4, to: 7.7);
    final swiped = time.progress(from: 8.9, to: 9.6);
    final folded = time.progress(from: 9.6, to: 9.9);
    final rows = [
      for (final (place, item) in texts.sampleQueue.indexed)
        EpisodeRow(
          detail: texts.formatBytes(ByteSize((38 + 7 * place) * 1000 * 1000)),
          item: item,
          selection: _selectable(place, selected: selected),
        ),
    ];
    return Stack(
      children: [
        TipRow(place: 0, child: rows.first),
        for (var place = 2; place < rows.length; place++)
          TipRow(
            place: place - folded,
            child: rows[place],
          ),
        // Over the deleted rows, and under the one that stays.
        if (binned > 0)
          Positioned.fill(
            top: TipBar.height,
            child: ColoredBox(color: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: binned)),
          ),
        if (swiped < 1)
          TipSwipedRow(
            place: 1 - binned,
            swiped: -swiped,
            child: rows[1],
          ),
        TipBar(
          child: selected.isEmpty
              ? AppBar(
                  automaticallyImplyLeading: false,
                  title: Text(texts.storage),
                )
              : SelectionBar(
                  actions: const [
                    IconButton(
                      icon: Icon(Icons.delete_outline),
                      onPressed: _nothing,
                    ),
                  ],
                  count: selected.length,
                  onEnd: _nothing,
                ),
        ),
        for (final (count, shown) in [
          (4, time.visible(from: 6.1, to: 7.6)),
          (1, time.visible(from: 9.9, to: 11.3)),
        ])
          if (shown > 0)
            Positioned(
              bottom: 12,
              left: 12,
              right: 12,
              child: Opacity(opacity: shown, child: _Deleted(count)),
            ),
        TipFinger(
          at: switch (seconds) {
            < 5.2 => Offset(
              250,
              TipRow.middleOf(2 * time.progress(from: 1.9, to: 2.4) + 1.8 * time.progress(from: 3.2, to: 3.7)),
            ),
            < 6.3 => _bin,
            < 8 => _undo,
            _ => Offset(290 - 230 * swiped, TipRow.middleOf(1)),
          },
          down:
              time.visible(from: 0.4, to: 1.9) +
              time.visible(from: 2.3, to: 3.1) +
              time.visible(from: 3.6, to: 5.1) +
              time.visible(from: 5.4, to: 6.2) +
              time.visible(from: 6.8, to: 7.7) +
              time.visible(from: 8.4, to: 9.8),
          hold: time.hold(from: 0.7) + time.hold(from: 3.9),
        ),
      ],
    );
  }
}

/// The message after the deletion of [count] episodes, with its "Undo".
class _Deleted extends StatelessWidget {
  const _Deleted(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return Material(
      borderRadius: cardRadius,
      color: colors.inverseSurface,
      child: Padding(
        padding: const .all(14),
        child: Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(
              context.texts.episodesDeleted(count: count),
              style: TextStyle(color: colors.onInverseSurface),
            ),
            Text(
              context.texts.undo,
              style: TextStyle(color: colors.inversePrimary),
            ),
          ],
        ),
      ),
    );
  }
}

/// The page of a podcast: its last episode comes at the end of the refresh.
class _PageRefresh extends StatelessWidget {
  const _PageRefresh(this.time);

  static const _artwork = 80.0;
  static const _top = TipBar.height + _artwork + 24;

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final episodes = context.texts.sampleEpisodes;
    final title = episodes.first.podcast.title;
    final fresh = time.progress(from: 4, to: 4.3);
    return Stack(
      children: [
        Positioned(
          left: 12,
          top: TipBar.height + 12,
          child: Artwork(
            fallbackTitle: title,
            size: _artwork,
            url: null,
          ),
        ),
        for (final (place, item) in episodes.indexed)
          Positioned(
            height: TipRow.height,
            left: 0,
            right: 0,
            top: _top + TipRow.height * (place - 1 + fresh),
            child: Opacity(
              opacity: place == 0 ? fresh : 1,
              child: EpisodeTile(item: item, readOnly: true),
            ),
          ),
        _Pull(
          bar: AppBar(
            automaticallyImplyLeading: false,
            title: Text(title),
          ),
          mark: Artwork(
            fallbackTitle: title,
            size: SpinningRefresh.size,
            url: null,
          ),
          time: time,
        ),
      ],
    );
  }
}

/// The podcasts: the counts of the new episodes come at the end of the refresh.
class _PodcastsRefresh extends StatelessWidget {
  const _PodcastsRefresh(this.time);

  static const _tile = 94.0;

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final fresh = time.progress(from: 4, to: 4.3);
    return Stack(
      children: [
        for (final (place, title) in texts.samplePodcasts.indexed)
          Positioned(
            left: 12 + (_tile + 12) * (place % 3),
            top: 112 + 154.0 * (place ~/ 3),
            child: Stack(
              children: [
                Artwork(
                  fallbackTitle: title,
                  size: _tile,
                  url: null,
                ),
                if (place % 3 == 0)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Transform.scale(
                      scale: fresh,
                      child: NewBadge(
                        colors: ColorScheme.of(context),
                        count: 1 + place ~/ 3,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        for (final (place, name) in [texts.sampleTech, texts.sampleHistory].indexed)
          Positioned(
            left: CategoryHeading.padding,
            top: 80 + 154.0 * place,
            child: CategoryTitle(name),
          ),
        _Pull(
          // The small phone is too narrow for the logo and the three buttons.
          bar: const FittedBox(
            child: SizedBox(
              height: TipBar.height,
              width: 220,
              child: PodcastsBar(
                isLow: false,
                onLatest: _nothing,
                onSearch: _nothing,
                onSettings: _nothing,
              ),
            ),
          ),
          color: AppLogo.color,
          mark: const AppLogo(size: SpinningRefresh.size),
          time: time,
        ),
      ],
    );
  }
}

/// The finger that pulls one of the two views, its [bar] and its [mark].
class _Pull extends StatelessWidget {
  const _Pull({
    required this.bar,
    required this.mark,
    required this.time,
    this.color,
  });

  final Widget bar;
  final Color? color;
  final Widget mark;
  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final pulled = time.progress(from: 0.9, to: 1.7);
    return LayoutBuilder(
      builder: (_, view) => Stack(
        children: [
          TipRefresh(
            color: color,
            mark: mark,
            pulled: pulled,
            shown: time.visible(from: 0.9, to: 4.2),
            // One turn each second, from the end of the pull.
            turns: time.seconds < 1.9 ? 0 : time.seconds - 1.9,
            width: view.maxWidth,
          ),
          TipBar(child: bar),
          TipFinger(
            at: Offset(view.maxWidth * 0.7, 190 + 130 * pulled),
            down: time.visible(from: 0.5, to: 2.1),
          ),
        ],
      ),
    );
  }
}

/// The rows of a tip do nothing.
void _nothing() {}

/// The row at [place] of a list with the places of [selected].
SelectableRow _selectable(
  int place, {
  required Set<int> selected,
}) {
  return SelectableRow(
    isSelected: selected.contains(place),
    isSelecting: selected.isNotEmpty,
    onLongPress: _nothing,
    onSelect: _nothing,
  );
}
