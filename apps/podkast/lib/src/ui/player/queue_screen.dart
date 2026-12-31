/// The "Up next" queue sheet.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/ordered_list.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/text_link.dart';

import '../../playback/playback.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../episode_row.dart';
import '../layout.dart';
import '../texts.dart';
import 'player_sheet.dart';

/// The "up next" queue, in the colours of each episode's podcast, so the
/// episodes of one podcast stand out together.
class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  /// From where the player came.
  static Route<void> route(BuildContext context) {
    return PlayerSheet(
      dock: PlayerDock.of(context),
      screen: const QueueScreen(),
    ).route(context);
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final playback = ref.watch(playbackProvider);
    final queue = ref.watch(upNextProvider);
    // No title bar: the sheet's handle is on top, and the headings of the
    // list say what is under them.
    return Scaffold(
      body: OrderedList(
        footer: queue.isEmpty ? const _EmptyQueue() : null,
        header: _NowPlayingHeader(playback: playback),
        items: queue,
        keyOf: (item) => ValueKey(item.key),
        onMove: (from, to) => playback.moveInQueue(from: from, to: to),
        // Its place now: the queue may have moved.
        onRemove: (item) async {
          final now = playback.upNext.value.indexOf(item);
          if (now >= 0) await playback.removeFromQueue(now);
        },
        // Clear of the status bar and the gesture bar; the screen's colour
        // goes under them.
        padding: MediaQuery.paddingOf(context),
        removeLabel: context.texts.removeFromQueue,
        rowBuilder: (item, index) => EpisodeRow(
          item: item,
          // Plays it now; the current episode goes first in line.
          onTap: () => playback.playFromQueue(index),
        ),
      ),
    );
  }
}

/// Under the "Up next" heading when nothing is queued: how to use the queue.
class _EmptyQueue extends StatelessWidget {
  const _EmptyQueue();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        screenMargin,
        8,
        screenMargin,
        screenMargin,
      ),
      child: Text(context.texts.queueEmpty),
    );
  }
}

/// The episode playing, above the queue: tapping a queued one swaps them.
/// Then the "Up next" heading, with the button that clears a queue not empty.
class _NowPlayingHeader extends ConsumerWidget {
  const _NowPlayingHeader({required this.playback});

  final Playback playback;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final current = ref.watch(nowPlayingProvider);
    return Column(
      crossAxisAlignment: .start,
      children: [
        if (current != null) ...[
          SectionHeading(context.texts.nowPlaying),
          EpisodeRow(item: current),
        ],
        SectionHeading(
          context.texts.upNext,
          // Hidden, it keeps its place: the heading does not move.
          action: Visibility(
            maintainAnimation: true,
            maintainSize: true,
            maintainState: true,
            visible: ref.watch(upNextProvider).isNotEmpty,
            child: TextLink(
              context.texts.clear,
              brand: true,
              onPressed: playback.clearQueue,
            ),
          ),
        ),
      ],
    );
  }
}
