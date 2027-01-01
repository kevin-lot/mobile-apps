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
          child: Artwork(fallbackTitle: podcast.title, size: 160, url: null),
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
          LabelledIcon(icon: const Icon(Icons.bedtime_outlined), label: texts.sleep),
          LabelledIcon(icon: const Icon(Icons.cast), label: texts.cast),
          LabelledIcon(icon: const QueueIcon(running: false), label: texts.upNext),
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
                decoration: BoxDecoration(borderRadius: .circular(4), color: colors.inverseSurface),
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
        TipBar(child: AppBar(automaticallyImplyLeading: false, title: Text(context.texts.upNext))),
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

/// A pull brings the logo down, and new episodes come.
class RefreshTip extends StatelessWidget {
  const RefreshTip(
    this.time, {
    super.key,
  });

  static const _tile = 94.0;

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final pulled = time.progress(from: 0.9, to: 1.7);
    final fresh = time.progress(from: 4, to: 4.3);
    return Stack(
      children: [
        for (final (place, title) in texts.samplePodcasts.indexed) ...[
          Positioned(
            left: 12 + (_tile + 12) * (place % 3),
            top: 112 + 154.0 * (place ~/ 3),
            child: Artwork(fallbackTitle: title, size: _tile, url: null),
          ),
          if (place.isEven)
            Positioned(
              right: Tip.stage.width - 100 - (_tile + 12) * (place % 3),
              top: 118 + 154.0 * (place ~/ 3),
              child: Transform.scale(
                scale: fresh,
                child: NewBadge(colors: ColorScheme.of(context), count: 1 + place ~/ 2),
              ),
            ),
        ],
        for (final (place, name) in [texts.sampleTech, texts.sampleHistory].indexed)
          Positioned(
            left: CategoryHeading.padding,
            top: 80 + 154.0 * place,
            child: CategoryTitle(name),
          ),
        TipRefresh(
          color: AppLogo.color,
          mark: const AppLogo(size: SpinningRefresh.size),
          pulled: pulled,
          shown: time.visible(from: 0.9, to: 4.2),
          // One turn each second, from the end of the pull.
          turns: time.seconds < 1.9 ? 0 : time.seconds - 1.9,
        ),
        TipBar(child: AppBar(automaticallyImplyLeading: false, title: Text(texts.podcasts))),
        TipFinger(
          at: Offset(270, 150 + 130 * pulled),
          down: time.visible(from: 0.5, to: 2.1),
        ),
      ],
    );
  }
}

/// A long press selects an episode, and a second one selects up to there.
class SelectRangeTip extends StatelessWidget {
  const SelectRangeTip(
    this.time, {
    super.key,
  });

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final count = switch (time.seconds) {
      < 1.6 => 0,
      < 3.6 => 1,
      _ => 4,
    };
    return _EpisodeSelection(
      finger: TipFinger(
        at: Offset(
          250,
          TipRow.middleOf(3 * time.progress(from: 2.1, to: 2.7)),
        ),
        down: time.visible(from: 0.6, to: 2.1) + time.visible(from: 2.6, to: 4.2),
        hold: switch (time.seconds) {
          < 2.1 => time.progress(from: 0.9, to: 1.6),
          _ => time.progress(from: 2.9, to: 3.6),
        },
      ),
      selected: {for (var place = 0; place < count; place++) place},
    );
  }
}

/// A long press selects an episode, then a tap selects each other one.
class SelectTip extends StatelessWidget {
  const SelectTip(
    this.time, {
    super.key,
  });

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final seconds = time.seconds;
    return _EpisodeSelection(
      finger: TipFinger(
        at: Offset(
          250,
          TipRow.middleOf(
            2 * time.progress(from: 2.1, to: 2.7) + time.progress(from: 3.5, to: 4),
          ),
        ),
        down: time.visible(from: 0.6, to: 2.1) + time.visible(from: 2.6, to: 3.4) + time.visible(from: 3.9, to: 4.7),
        hold: seconds < 2.1 ? time.progress(from: 0.9, to: 1.6) : 0,
      ),
      selected: {
        if (seconds >= 1.6) 0,
        if (seconds >= 3) 2,
        if (seconds >= 4.3) 3,
      },
    );
  }
}

/// A swipe deletes a download, and the message has "Undo".
class StorageTip extends StatelessWidget {
  const StorageTip(
    this.time, {
    super.key,
  });

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final swiped = time.progress(from: 1.1, to: 1.8);
    final folded = time.progress(from: 1.8, to: 2.1);
    final rows = [
      for (final (place, item) in texts.sampleQueue.indexed)
        EpisodeRow(
          detail: texts.formatBytes(ByteSize((38 + 7 * place) * 1000 * 1000)),
          item: item,
        ),
    ];
    return Stack(
      children: [
        TipRow(place: 0, child: rows.first),
        for (var place = 2; place < 5; place++) TipRow(place: place - folded, child: rows[place]),
        if (swiped < 1) TipSwipedRow(place: 1, swiped: -swiped, child: rows[1]),
        TipBar(child: AppBar(automaticallyImplyLeading: false, title: Text(texts.storage))),
        Positioned(
          bottom: 12,
          left: 12,
          right: 12,
          child: Opacity(
            opacity: time.visible(from: 2.1, to: 4.6),
            child: const _Deleted(),
          ),
        ),
        TipFinger(
          at: Offset(290 - 230 * swiped, TipRow.middleOf(1)),
          down: time.visible(from: 0.6, to: 2),
        ),
      ],
    );
  }
}

/// The message after a deletion, with its "Undo".
class _Deleted extends StatelessWidget {
  const _Deleted();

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
              context.texts.episodesDeleted(count: 1),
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

/// The page of a podcast with the episodes at the places of [selected].
class _EpisodeSelection extends StatelessWidget {
  const _EpisodeSelection({
    required this.finger,
    required this.selected,
  });

  final TipFinger finger;
  final Set<int> selected;

  @override
  Widget build(BuildContext context) {
    final episodes = context.texts.sampleEpisodes;
    return Stack(
      children: [
        for (final (place, item) in episodes.indexed)
          TipRow(
            place: place.toDouble(),
            child: EpisodeTile(
              item: item,
              readOnly: true,
              selection: SelectableRow(
                isSelected: selected.contains(place),
                isSelecting: selected.isNotEmpty,
                onLongPress: _nothing,
                onSelect: _nothing,
              ),
            ),
          ),
        TipBar(
          child: selected.isEmpty
              ? AppBar(
                  automaticallyImplyLeading: false,
                  title: Text(episodes.first.podcast.title),
                )
              : SelectionBar(actions: const [], count: selected.length, onEnd: _nothing),
        ),
        finger,
      ],
    );
  }
}

/// The rows of a tip do nothing.
void _nothing() {}
