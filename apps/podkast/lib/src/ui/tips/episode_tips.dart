/// The animations of the tips on the lists of episodes and on the player.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/spinning_refresh.dart';
import 'package:shared_ui/swipe_to_remove.dart';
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
        _Row(
          place: dragged,
          child: EpisodeRow(item: queue.first),
        ),
        _Row(
          place: 3 - folded,
          child: EpisodeRow(item: queue[3]),
        ),
        _Row(
          place: 4 - folded,
          child: EpisodeRow(item: queue[4]),
        ),
        if (swiped < 1)
          _SwipedRow(
            place: 1 + dragged,
            swiped: swiped,
            child: EpisodeRow(item: queue[1]),
          ),
        _Row(
          lifted: time.isBetween(from: 1.5, to: 2.8),
          place: 2 - 2 * dragged,
          child: EpisodeRow(item: queue[2]),
        ),
        _Bar(child: AppBar(automaticallyImplyLeading: false, title: Text(context.texts.upNext))),
        if (time.seconds < 3.2)
          TipFinger(
            at: Offset(250, _Row.middleOf(2 - 2 * dragged)),
            down: time.visible(from: 0.5, to: 3),
            hold: time.isBetween(from: 0.8, to: 1.7) ? time.progress(from: 0.8, to: 1.5) : 0,
          )
        else
          TipFinger(
            at: Offset(80 + 240 * swiped, _Row.middleOf(2)),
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
    final shown = time.visible(from: 0.9, to: 4.2);
    final fresh = time.progress(from: 4, to: 4.3);
    const size = SpinningMark.size;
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
        Positioned(
          left: (Tip.stage.width - size) / 2,
          top: _Bar.height - size + (SpinningRefresh.restsAt + size) * pulled,
          child: Opacity(
            opacity: shown,
            child: SpinningMark(
              color: AppLogo.color,
              mark: const AppLogo(size: size),
              // One turn each second, from the end of the pull.
              turns: AlwaysStoppedAnimation(time.seconds < 1.9 ? 0 : time.seconds - 1.9),
            ),
          ),
        ),
        _Bar(child: AppBar(automaticallyImplyLeading: false, title: Text(texts.podcasts))),
        TipFinger(
          at: Offset(270, 150 + 130 * pulled),
          down: time.visible(from: 0.5, to: 2.1),
        ),
      ],
    );
  }
}

/// A long press selects an episode, and a second one selects up to there.
class SelectTip extends StatelessWidget {
  const SelectTip(
    this.time, {
    super.key,
  });

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final episodes = context.texts.sampleEpisodes;
    final count = switch (time.seconds) {
      < 1.6 => 0,
      < 3.6 => 1,
      _ => 4,
    };
    return Stack(
      children: [
        for (final (place, item) in episodes.indexed)
          _Row(
            place: place.toDouble(),
            child: EpisodeTile(
              item: item,
              readOnly: true,
              selection: count == 0
                  ? null
                  : EpisodeSelection(
                      onRange: _nothing,
                      onToggle: _nothing,
                      selected: place < count,
                    ),
            ),
          ),
        _Bar.selection(count: count, title: episodes.first.podcast.title),
        TipFinger(
          at: Offset(
            250,
            _Row.middleOf(3 * time.progress(from: 2.1, to: 2.7)),
          ),
          down: time.visible(from: 0.6, to: 2.1) + time.visible(from: 2.6, to: 4.2),
          hold: switch (time.seconds) {
            < 2.1 => time.progress(from: 0.9, to: 1.6),
            _ => time.progress(from: 2.9, to: 3.6),
          },
        ),
      ],
    );
  }
}

/// A swipe deletes a download, then a long press and a tap select two.
class StorageTip extends StatelessWidget {
  const StorageTip(
    this.time, {
    super.key,
  });

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    final queue = texts.sampleQueue;
    final swiped = time.progress(from: 1.1, to: 1.8);
    final folded = time.progress(from: 1.8, to: 2.1);
    final first = time.seconds >= 5;
    final second = time.seconds >= 6.4;
    Widget row(
      int place, {
      bool selected = false,
    }) {
      return EpisodeRow(
        detail: texts.formatBytes(ByteSize((38 + 7 * place) * 1000 * 1000)),
        item: queue[place],
        selected: selected,
        trailing: selected ? const Icon(Icons.check_circle) : null,
      );
    }

    return Stack(
      children: [
        _Row(place: 0, child: row(0, selected: first)),
        _Row(place: 2 - folded, child: row(2)),
        _Row(
          place: 3 - folded,
          child: row(3, selected: second),
        ),
        _Row(place: 4 - folded, child: row(4)),
        if (swiped < 1) _SwipedRow(place: 1, swiped: -swiped, child: row(1)),
        _Bar.selection(
          count: (first ? 1 : 0) + (second ? 1 : 0),
          title: texts.storage,
        ),
        Positioned(
          bottom: 12,
          left: 12,
          right: 12,
          child: Opacity(
            opacity: time.visible(from: 2.1, to: 3.9),
            child: const _Deleted(),
          ),
        ),
        if (time.seconds < 3)
          TipFinger(
            at: Offset(290 - 230 * swiped, _Row.middleOf(1)),
            down: time.visible(from: 0.6, to: 2),
          )
        else
          TipFinger(
            at: Offset(
              230,
              _Row.middleOf(2 * time.progress(from: 5.4, to: 6)),
            ),
            down: time.visible(from: 4, to: 5.4) + time.visible(from: 5.9, to: 6.8),
            hold: time.seconds < 5.4 ? time.progress(from: 4.3, to: 5) : 0,
          ),
      ],
    );
  }
}

/// The bar at the top of the small phone.
class _Bar extends StatelessWidget {
  const _Bar({required this.child});

  /// With [count] selected rows; the [title] of the list without any.
  _Bar.selection({
    required int count,
    required String title,
  }) : child = count == 0
           ? AppBar(automaticallyImplyLeading: false, title: Text(title))
           : SelectionBar(actions: const [], count: count, onEnd: _nothing);

  static const double height = kToolbarHeight;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      height: height,
      left: 0,
      right: 0,
      top: 0,
      child: child,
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
              context.texts.episodeDeleted,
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

/// A row of a list, under the bar.
class _Row extends StatelessWidget {
  const _Row({
    required this.child,
    required this.place,
    this.lifted = false,
  });

  static const height = 72.0;

  final Widget child;
  final bool lifted;

  /// Also between two places.
  final double place;

  static double middleOf(double place) {
    return _Bar.height + height * (place + 0.5);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      height: height,
      left: 0,
      right: 0,
      top: _Bar.height + height * place,
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        elevation: lifted ? 6 : 0,
        child: child,
      ),
    );
  }
}

/// A row that the finger swipes: from -1, gone to the left, to 1, to the right.
class _SwipedRow extends StatelessWidget {
  const _SwipedRow({
    required this.child,
    required this.place,
    required this.swiped,
  });

  final Widget child;
  final double place;
  final double swiped;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      height: _Row.height,
      left: 0,
      right: 0,
      top: _Bar.height + _Row.height * place,
      child: Stack(
        fit: .expand,
        children: [
          if (swiped != 0) RemoveBackground(alignment: swiped < 0 ? .centerRight : .centerLeft),
          FractionalTranslation(
            translation: Offset(swiped, 0),
            child: Material(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// The rows of a tip do nothing.
void _nothing() {}
