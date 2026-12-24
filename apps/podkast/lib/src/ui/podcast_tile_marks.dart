/// What a podcast's tile shows besides its artwork: the podcast playing,
/// its new episodes, a folder of the phone, and the episodes left to listen to.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../library/podcast_stats.dart';
import 'motion.dart';
import 'podcast_colors.dart';

/// Three bars that move while [playing]. One small animation, drawn apart
/// from the rest of the screen. Still without animations.
class EqualizerBars extends StatelessWidget {
  const EqualizerBars({
    super.key,
    required this.color,
    required this.playing,
    required this.size,
  });

  /// One loop of the bars.
  static const period = Duration(milliseconds: 1400);

  final Color color;
  final bool playing;
  final double size;

  @override
  Widget build(BuildContext context) => Looping(
    builder: (context, time) => RepaintBoundary(
      child: CustomPaint(
        key: const ValueKey('equalizer'),
        painter: _BarsPainter(color: color, playing: playing, time: time),
        size: Size.square(size),
      ),
    ),
    // In pause, from the start: bars of different heights.
    from: 0.2,
    period: period,
    running: playing,
  );
}

/// On the corner of a tile: the episodes of the podcast are on this phone.
class LocalMark extends StatelessWidget {
  const LocalMark({super.key, required this.colors});

  final ColorScheme colors;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: colors.secondaryContainer,
      shape: BoxShape.circle,
    ),
    key: const ValueKey('local-mark'),
    padding: const EdgeInsets.all(3),
    // No label of its own: the tile's tooltip says "on this phone".
    child: Icon(Icons.folder, color: colors.onSecondaryContainer, size: 14),
  );
}

/// On a tile's corner: how many episodes are new (arrived since its page
/// was last open, not started), 9+ from 10.
class NewBadge extends StatelessWidget {
  const NewBadge({super.key, required this.colors, required this.count});

  final ColorScheme colors;
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 22),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(11),
      color: colors.primary,
    ),
    key: const ValueKey('new-badge'),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    child: Text(
      _shortCount(count),
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: colors.onPrimary, fontWeight: FontWeight.bold),
      textAlign: TextAlign.center,
    ),
  );
}

/// A ring and a badge on the tile of the podcast in the player. The badge
/// shows an equalizer while it plays and a pause sign when paused.
class NowPlayingMark extends StatelessWidget {
  const NowPlayingMark({
    super.key,
    required this.colors,
    required this.playing,
    required this.radius,
    required this.shown,
    required this.size,
  });

  final ColorScheme colors;
  final bool playing;
  final BorderRadius radius;
  final bool shown;
  final double size;

  @override
  Widget build(BuildContext context) {
    final duration = motionDuration(context, const Duration(milliseconds: 250));
    final badge = (size / 4).clamp(20.0, 32.0);
    return AnimatedOpacity(
      duration: duration,
      key: const ValueKey('now-playing-mark'),
      opacity: shown ? 1 : 0,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: colors.primary, width: 3),
                borderRadius: radius,
              ),
            ),
          ),
          Positioned(
            bottom: 6,
            right: 6,
            child: AnimatedScale(
              curve: Curves.easeOutBack,
              duration: duration,
              scale: shown ? 1 : 0.4,
              child: Container(
                decoration: BoxDecoration(
                  color: colors.primary,
                  shape: BoxShape.circle,
                ),
                height: badge,
                width: badge,
                child: Center(
                  child: EqualizerBars(
                    color: colors.onPrimary,
                    playing: playing,
                    size: badge * 0.5,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Under a tile: episodes started and episodes not finished, with counts.
/// Empty until the episodes are known, so all tiles keep one height.
class TileCounts extends StatelessWidget {
  const TileCounts({super.key, required this.colors, required this.counts});

  static const height = 22.0;

  final ColorScheme colors;
  final ListeningCounts? counts;

  @override
  Widget build(BuildContext context) {
    final counts = this.counts;
    if (counts == null) return const SizedBox(height: height);
    final ListeningCounts(:started, :unplayed) = counts;
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.only(left: 2, top: 4),
        child: FittedBox(
          alignment: AlignmentDirectional.centerStart,
          fit: BoxFit.scaleDown,
          child: Row(
            key: const ValueKey('tile-counts'),
            children: [
              if (started > 0) ...[
                _Count(
                  color: colors.started,
                  count: started,
                  icon: Icons.timelapse,
                ),
                const SizedBox(width: 10),
              ],
              unplayed == 0
                  ? Icon(Icons.done_all, color: colors.unplayed, size: 14)
                  : _Count(
                      color: colors.unplayed,
                      count: unplayed,
                      icon: Icons.library_music,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({required this.color, required this.playing, required this.time})
    : super(repaint: time);

  /// For each bar: how many ups and downs in a loop, and where it starts.
  /// Whole numbers of ups and downs: the loop has no jump.
  static const _waves = [(2, 0.0), (3, 0.35), (1, 0.7)];

  final Color color;
  final bool playing;
  final Animation<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width / 5;
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    for (final (i, (ups, from)) in _waves.indexed) {
      final wave = math.sin(2 * math.pi * (ups * time.value + from));
      final height = size.height * (0.35 + 0.65 * (0.5 + 0.5 * wave));
      final x = width * (2 * i + 0.5) + width / 2;
      canvas.drawLine(
        Offset(x, size.height - width / 2),
        Offset(x, size.height - height + width / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.playing != playing;
}

class _Count extends StatelessWidget {
  const _Count({required this.color, required this.count, required this.icon});

  final Color color;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: .min,
    children: [
      Icon(icon, color: color, size: 14),
      const SizedBox(width: 2),
      Text(
        _shortCount(count),
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.bold),
      ),
    ],
  );
}

/// Short, so the line fits narrow tiles: the tooltip has the number.
String _shortCount(int count) => count > 9 ? '9+' : '$count';
