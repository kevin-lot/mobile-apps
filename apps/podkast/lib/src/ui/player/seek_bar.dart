/// The full player's seek bar.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../playback/episode_player.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../formatting.dart';
import '../motion.dart';

/// The position in the episode: drag to seek (the speaker's, while
/// casting), elapsed and remaining time under it.
class SeekBar extends ConsumerStatefulWidget {
  const SeekBar({super.key});

  /// The touch height of a [Slider]; its track is in the middle.
  static const height = kMinInteractiveDimension;

  /// The track of the [Slider], set in its theme.
  static const trackHeight = 4.0;

  /// From the top of the seek bar to its visible track.
  static const trackTop = (height - trackHeight) / 2;

  @override
  ConsumerState<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends ConsumerState<SeekBar> {
  /// How long the thumb takes to reach a new position.
  static const glide = Duration(milliseconds: 250);

  /// Between the track and the times.
  static const _timesGap = 6.0;

  /// Position under the thumb while dragging, so it doesn't jump back.
  double? _dragMs;

  @override
  Widget build(BuildContext context) {
    final PlayState(:buffered, :duration, position: at) = ref.watch(
      playStateProvider,
    );
    final totalMs = (duration?.inMilliseconds ?? 0).toDouble();
    // A slider needs a max above its min, also before the length is known.
    final sliderMax = totalMs == 0 ? 1.0 : totalMs;
    final positionMs =
        _dragMs ?? at.inMilliseconds.toDouble().clamp(0.0, totalMs);
    final position = Duration(milliseconds: positionMs.round());
    final remaining = Duration(milliseconds: (totalMs - positionMs).round());
    final text = Theme.of(context).textTheme.labelMedium;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: SeekBar.height),
      child: Stack(
        children: [
          // The thumb glides to a new position (±10 s, a tap on the bar); it
          // follows the finger at once while dragging.
          Positioned(
            height: SeekBar.height,
            left: 0,
            right: 0,
            top: 0,
            child: TweenAnimationBuilder<double>(
              builder: (context, shownMs, _) => SliderTheme(
                // Set, not a default: the gaps of the player depend on it.
                data: SliderTheme.of(context)
                    .copyWith(trackHeight: SeekBar.trackHeight),
                child: Slider(
                  max: sliderMax,
                  onChangeEnd: totalMs == 0
                      ? null
                      : (value) async {
                          final to = Duration(milliseconds: value.round());
                          await ref.read(episodePlayerProvider).seek(to);
                          if (mounted) setState(() => _dragMs = null);
                        },
                  onChanged: totalMs == 0
                      ? null
                      : (value) => setState(() => _dragMs = value),
                  secondaryTrackValue: buffered?.inMilliseconds
                      .toDouble()
                      .clamp(0.0, sliderMax),
                  value: shownMs.clamp(0.0, sliderMax),
                ),
              ),
              curve: Curves.easeOutCubic,
              duration: _dragMs != null
                  ? Duration.zero
                  : motionDuration(context, glide),
              tween: Tween(end: positionMs),
            ),
          ),
          // Close under the track, in the touch area: the finger still drags.
          // Not positioned: a larger font makes the seek bar higher.
          Padding(
            padding: const EdgeInsets.fromLTRB(
              24,
              SeekBar.trackTop + SeekBar.trackHeight + _timesGap,
              24,
              0,
            ),
            child: IgnorePointer(
              child: Row(
                mainAxisAlignment: .spaceBetween,
                children: [
                  Text(formatPosition(position), style: text),
                  Text(
                    totalMs == 0 ? '--:--' : '-${formatPosition(remaining)}',
                    style: text,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
