/// The "Up next" queue sheet.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/text_link.dart';

import '../../models/podcast_episode.dart';
import '../../playback/playback.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../common.dart';
import '../episode_row.dart';
import '../layout.dart';
import '../podcast_colors.dart';
import '../swipe_to_remove.dart';

/// The "up next" queue, in the colours of each episode's podcast, so the
/// episodes of one podcast stand out together.
class QueueScreen extends ConsumerStatefulWidget {
  const QueueScreen({super.key});

  /// From where the player came: the left in landscape, the bottom if not.
  static Route<void> route(BuildContext context) =>
      PlayerDock.of(context) == PlayerDock.side
      ? slideInRoute(
          context,
          (_) => const QueueScreen(),
          colors: (child) => NowPlayingColors(child: child),
        )
      : slideUpRoute(
          context,
          (_) => const NowPlayingColors(child: QueueScreen()),
        );

  @override
  ConsumerState<QueueScreen> createState() => _QueueScreenState();
}

/// Under the "Up next" heading when nothing is queued: how to use the queue.
class _EmptyQueue extends StatelessWidget {
  const _EmptyQueue();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(screenMargin, 8, screenMargin, screenMargin),
    child: Text(
      'Nothing queued.\n\nUse “Play next” in an episode’s menu. Then drag to '
      'reorder, or swipe to remove.',
    ),
  );
}

/// The episode playing, above the queue: tapping a queued one swaps them.
/// Then the "Up next" heading, with the button that clears a queue not empty.
class _NowPlayingHeader extends ConsumerWidget {
  const _NowPlayingHeader({required this.playback});

  final Playback playback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(nowPlayingProvider);
    return Column(
      crossAxisAlignment: .start,
      children: [
        if (current != null) ...[
          const SectionHeading('Now playing'),
          EpisodeRow(item: current),
        ],
        SectionHeading(
          'Up next',
          // Hidden, it keeps its place: the heading does not move.
          action: Visibility(
            maintainAnimation: true,
            maintainSize: true,
            maintainState: true,
            visible: ref.watch(upNextProvider).isNotEmpty,
            child: TextLink(
              'Clear',
              destructive: true,
              onPressed: playback.clearQueue,
            ),
          ),
        ),
      ],
    );
  }
}

class _QueueScreenState extends ConsumerState<QueueScreen> {
  /// The rows of the last build; null before the first one, whose rows are
  /// there from the start.
  Set<Key>? _shown;

  static Key _keyOf(PodcastEpisode item) => ValueKey(item.key);

  @override
  Widget build(BuildContext context) {
    final playback = ref.watch(playbackProvider);
    final queue = ref.watch(upNextProvider);
    final before = _shown;
    _shown = {for (final item in queue) _keyOf(item)};
    // No title bar: the sheet's handle is on top, and the headings of the
    // list say what is under them.
    return Scaffold(
      body: ReorderableListView.builder(
        footer: queue.isEmpty ? const _EmptyQueue() : null,
        header: _NowPlayingHeader(playback: playback),
        // Clear of the status bar and the gesture bar; the screen's colour
        // goes under them.
        padding: MediaQuery.paddingOf(context),
        itemBuilder: (context, index) {
          final item = queue[index];
          final key = _keyOf(item);
          return SwipeToRemove(
            key: key,
            label: 'Remove from queue',
            // Its place when it has folded: the queue may have moved. No ref:
            // the page may be closed.
            onRemove: () async {
              final now = playback.upNext.value.indexOf(item);
              if (now >= 0) await playback.removeFromQueue(now);
            },
            unfolds: before != null && !before.contains(key),
            child: Column(
              mainAxisSize: .min,
              children: [
                EpisodeRow(
                  item: item,
                  // Plays it now; the current episode goes first in line.
                  onTap: () => playback.playFromQueue(index),
                  trailing: ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.drag_handle),
                    ),
                  ),
                ),
                // Same separators as the episode lists.
                if (index < queue.length - 1) const ListDivider(),
              ],
            ),
          );
        },
        itemCount: queue.length,
        // Indexes already adjusted for the removed item.
        onReorderItem: playback.moveInQueue,
      ),
    );
  }
}
