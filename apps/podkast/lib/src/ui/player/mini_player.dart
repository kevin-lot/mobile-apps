/// The compact player bar under each screen (portrait).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';

import '../../models/podcast_episode.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../artwork.dart';
import '../motion.dart';
import '../queue_flight.dart';
import 'controls.dart';
import 'drag_to_open.dart';
import 'player_screen.dart';

/// The compact player, docked at the bottom of a screen. A tap opens the full
/// player; a drag up moves it with the finger.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  /// The artwork fills the bar, between its margins.
  static const _artwork =
      bottomBarHeight - PlaybackProgressBar.thickness - 2 * _margin;

  static const _margin = 12.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(playbackProvider);
    final nowPlaying = ref.watch(nowPlayingProvider);
    final colors = Theme.of(context).colorScheme;
    final idle = nowPlaying == null;

    return Material(
      color: colors.surfaceContainer,
      child: SafeArea(
        top: false,
        child: DragToOpen(
          axis: Axis.vertical,
          enabled: !idle,
          child: InkWell(
            onTap: idle
                ? null
                : () => Navigator.of(context).push(PlayerScreen.route(context)),
            child: Column(
              mainAxisSize: .min,
              children: [
                // Idle: the same height as the progress bar.
                idle
                    ? const SizedBox(height: PlaybackProgressBar.thickness)
                    : const PlaybackProgressBar(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    _margin,
                    _margin,
                    4,
                    _margin,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _Swap(
                          id: nowPlaying,
                          child: Row(
                            children: [
                              PlayedOutline(
                                builder: (side) => FlightTarget(
                                  child: Artwork(
                                    size: side,
                                    url: nowPlaying?.artworkUrl,
                                  ),
                                ),
                                size: _artwork,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: idle
                                    ? const IdleTitles()
                                    : NowPlayingTitles(nowPlaying: nowPlaying),
                              ),
                            ],
                          ),
                        ),
                      ),
                      TransportButtons(playback: playback),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// At a change of episode, the old one goes down out of the bar and the new
/// one comes up.
class _Swap extends StatelessWidget {
  const _Swap({required this.child, required this.id});

  static const duration = Duration(milliseconds: 350);

  final Widget child;

  /// The episode shown; null: nothing.
  final PodcastEpisode? id;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: AnimatedSwitcher(
      duration: motionDuration(context, duration),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, ?current],
      ),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => SlideTransition(
        position: Tween(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(animation),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: KeyedSubtree(key: ValueKey(id), child: child),
    ),
  );
}
