import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// The outline of a play button: an arc, in the primary color of the theme,
/// tells how much of the episode was played.
class ProgressPlayIcon extends StatelessWidget {
  const ProgressPlayIcon({
    super.key,
    required this.fraction,
    required this.icon,
    this.color,
    this.size = 36,
  });

  /// The icon's; the scheme's primary by default.
  final Color? color;

  /// Listened share of the episode, from 0 to 1.
  final double fraction;

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ProgressRing(
      fraction: fraction,
      size: size,
      child: SwapIcon(
        icon,
        color: color ?? Theme.of(context).colorScheme.primary,
        size: size * 0.55,
      ),
    );
  }
}

/// A faint ring around [child], with a primary-coloured arc growing
/// clockwise from 12 o'clock: listening progress, download progress.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.fraction,
    required this.size,
    this.child,
    this.strokeWidth = 3,
  });

  /// How long the ring takes to reach a new [fraction]: it glides, the
  /// steps of a download do not show.
  static const glide = Duration(milliseconds: 400);

  final Widget? child;

  /// From 0 to 1.
  final double fraction;

  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        builder: (context, shown, child) => CustomPaint(
          painter: RingPainter(
            fraction: shown,
            progress: colors.primary,
            stroke: strokeWidth,
            track: colors.outlineVariant,
          ),
          child: child,
        ),
        curve: Curves.easeOut,
        duration: motionDuration(context, glide),
        // From the fraction shown to the new one; none at first.
        tween: Tween(end: fraction.clamp(0.0, 1.0)),
        child: Center(child: child),
      ),
    );
  }
}

/// The track and the arc of a [ProgressRing].
@visibleForTesting
class RingPainter extends CustomPainter {
  RingPainter({
    required this.fraction,
    required this.progress,
    required this.stroke,
    required this.track,
  });

  final double fraction;
  final Color progress;
  final double stroke;
  final Color track;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - stroke / 2,
    );
    Paint ring(Color color) {
      return Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
    }

    canvas.drawArc(rect, 0, 2 * math.pi, false, ring(track));
    if (fraction > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * fraction,
        false,
        ring(progress),
      );
    }
  }

  @override
  bool shouldRepaint(RingPainter old) {
    return old.fraction != fraction || old.stroke != stroke || old.track != track || old.progress != progress;
  }
}
