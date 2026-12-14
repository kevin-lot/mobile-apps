/// The "Up next" queue sheet.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';

import '../../models/podcast_episode.dart';
import '../../playback/playback.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../artwork.dart';
import '../common.dart';
import '../layout.dart';
import '../motion.dart';
import '../podcast_colors.dart';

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

/// A row of [item] in its podcast's colours (from the [Theme] above it): a
/// strip on the left, and its icons.
class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow({required this.item, this.onTap, this.trailing});

  final PodcastEpisode item;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: primary, width: 4)),
      ),
      key: const ValueKey('podcast-strip'),
      child: ListTileTheme.merge(
        iconColor: primary,
        child: ListTile(
          leading: Artwork(size: 48, url: item.artworkUrl),
          onTap: onTap,
          subtitle: Text(
            item.podcast.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          title: Text(
            item.episode.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: trailing,
        ),
      ),
    );
  }
}

/// The episode playing, above the queue: tapping a queued one swaps them.
/// Then the "Up next" heading, with the button that clears the queue.
class _NowPlayingHeader extends ConsumerWidget {
  const _NowPlayingHeader({required this.playback});

  final Playback playback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(nowPlayingProvider);
    final heading = Theme.of(context).textTheme.titleMedium;
    return Column(
      crossAxisAlignment: .start,
      children: [
        if (current != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              screenMargin,
              4,
              screenMargin,
              4,
            ),
            child: Text('Now playing', style: heading),
          ),
          _EpisodeRow(item: current),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(screenMargin, 8, 8, 0),
          child: Row(
            children: [
              Expanded(child: Text('Up next', style: heading)),
              TextButton(
                onPressed: playback.clearQueue,
                child: const Text('Clear'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A row of the queue that unfolds when [unfolds] (an episode just added). Its
/// button, or a swipe to either side, folds it away before [onRemove].
class _QueueRow extends StatefulWidget {
  const _QueueRow({
    super.key,
    required this.builder,
    required this.onRemove,
    required this.unfolds,
  });

  static const duration = Duration(milliseconds: 250);

  /// For a swiped row to leave the screen, or to come back.
  static const swipeDuration = Duration(milliseconds: 200);

  /// The row, given the action of its remove button.
  final Widget Function(VoidCallback remove) builder;

  final Future<void> Function() onRemove;
  final bool unfolds;

  @override
  State<_QueueRow> createState() => _QueueRowState();
}

class _QueueRowState extends State<_QueueRow>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    value: widget.unfolds ? 0 : 1,
    vsync: this,
  );
  late final _curve = CurvedAnimation(
    curve: Curves.easeOutCubic,
    parent: _controller,
    reverseCurve: Curves.easeInCubic,
  );
  var _removing = false;

  @override
  Widget build(BuildContext context) => SizeTransition(
    sizeFactor: _curve,
    child: FadeTransition(
      opacity: _curve,
      child: Dismissible(
        background: const _RemoveBackground(alignment: Alignment.centerLeft),
        key: const ValueKey('swipe-to-remove'),
        movementDuration: motionDuration(context, _QueueRow.swipeDuration),
        onDismissed: (_) => _remove(),
        // The row folds itself away.
        resizeDuration: null,
        secondaryBackground: const _RemoveBackground(
          alignment: Alignment.centerRight,
        ),
        child: widget.builder(_remove),
      ),
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = motionDuration(context, _QueueRow.duration);
    if (_controller.isDismissed && !_removing) _controller.forward();
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _remove() async {
    if (_removing) return;
    _removing = true;
    final onRemove = widget.onRemove;
    try {
      await _controller.reverse().orCancel;
    } on TickerCanceled {
      // The page closed during the fold: the episode still goes.
    }
    await onRemove();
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
      body: queue.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'Nothing queued.\n\nUse “Play next” in an episode’s menu, '
                  'then reorder here: queued episodes play one after '
                  'another.',
                  textAlign: .center,
                ),
              ),
            )
          : ReorderableListView.builder(
              header: _NowPlayingHeader(playback: playback),
              // Clear of the status bar and the gesture bar; the screen's
              // colour goes under them.
              padding: MediaQuery.paddingOf(context),
              itemBuilder: (context, index) {
                final item = queue[index];
                final key = _keyOf(item);
                return _QueueRow(
                  builder: (remove) => Column(
                    mainAxisSize: .min,
                    children: [
                      PodcastColors(
                        podcast: item.podcast,
                        child: _EpisodeRow(
                          item: item,
                          // Plays it now; the current episode goes first in
                          // line.
                          onTap: () => playback.playFromQueue(index),
                          trailing: Row(
                            mainAxisSize: .min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: remove,
                                tooltip: 'Remove from queue',
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                child: const Padding(
                                  padding: EdgeInsets.all(8),
                                  child: Icon(Icons.drag_handle),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Same separators as the episode lists.
                      if (index < queue.length - 1) const ListDivider(),
                    ],
                  ),
                  key: key,
                  // Its place when it has folded: the queue may have moved. No
                  // ref: the page may be closed.
                  onRemove: () async {
                    final now = playback.upNext.value.indexOf(item);
                    if (now >= 0) await playback.removeFromQueue(now);
                  },
                  unfolds: before != null && !before.contains(key),
                );
              },
              itemCount: queue.length,
              // Indexes already adjusted for the removed item.
              onReorderItem: playback.moveInQueue,
            ),
    );
  }
}

/// What a swiped row uncovers: the icon of the remove button, on the side that
/// the row leaves.
class _RemoveBackground extends StatelessWidget {
  const _RemoveBackground({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.errorContainer,
      child: Align(
        alignment: alignment,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Icon(
            Icons.remove_circle_outline,
            color: colors.onErrorContainer,
          ),
        ),
      ),
    );
  }
}
