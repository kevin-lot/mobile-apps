/// An outline around an [Artwork] that fills as the episode plays.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'artwork.dart';

/// The track and the progress of a [ProgressOutline].
@visibleForTesting
class OutlinePainter extends CustomPainter {
  OutlinePainter({
    required this.fraction,
    required this.progress,
    required this.radius,
    required this.stroke,
    required this.track,
  });

  final double fraction;
  final Color progress;
  final double radius;
  final double stroke;
  final Color track;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final path = outlinePath(
      (Offset.zero & size).deflate(stroke / 2),
      radius,
    );
    Paint line(Color color) {
      return Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
    }

    canvas.drawPath(path, line(track));
    if (fraction <= 0) return;
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * fraction),
      line(progress),
    );
  }

  @override
  bool shouldRepaint(OutlinePainter old) {
    return old.fraction != fraction ||
        old.progress != progress ||
        old.radius != radius ||
        old.stroke != stroke ||
        old.track != track;
  }
}

/// A faint outline around [child], an [Artwork] of [innerSide], with a
/// primary-coloured line that grows clockwise from 12 o'clock.
class ProgressOutline extends StatelessWidget {
  const ProgressOutline({
    super.key,
    required this.child,
    required this.fraction,
    required this.size,
    this.strokeWidth = defaultStroke,
  });

  /// Thin on a small artwork: the mini and side players.
  static const defaultStroke = 2.0;

  /// Between the artwork and the outline.
  static const gap = 2.0;

  final Widget child;

  /// From 0 to 1. No glide: the position moves a little at a time.
  final double fraction;

  final double size;
  final double strokeWidth;

  /// The side of the artwork in an outline of [size].
  static double innerSide({
    required double size,
    required double strokeWidth,
  }) {
    return math.max(0, size - 2 * (strokeWidth + gap));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final inner = innerSide(size: size, strokeWidth: strokeWidth);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        foregroundPainter: OutlinePainter(
          fraction: fraction.clamp(0.0, 1.0),
          progress: colors.primary,
          // Concentric with the artwork's corners.
          radius: Artwork.radiusOf(inner) + gap + strokeWidth / 2,
          stroke: strokeWidth,
          track: colors.outlineVariant,
        ),
        // Its own layer: a new position does not paint the image again.
        child: Center(child: RepaintBoundary(child: child)),
      ),
    );
  }
}

/// The rounded square on [rect], from 12 o'clock and clockwise: the way the
/// progress grows.
Path outlinePath(
  Rect rect,
  double radius,
) {
  final r = math.min(radius, rect.shortestSide / 2);
  Rect corner({
    required double left,
    required double top,
  }) {
    return Rect.fromLTWH(left, top, 2 * r, 2 * r);
  }

  return Path()
    ..moveTo(rect.center.dx, rect.top)
    ..lineTo(rect.right - r, rect.top)
    ..arcTo(
      corner(left: rect.right - 2 * r, top: rect.top),
      -math.pi / 2,
      math.pi / 2,
      false,
    )
    ..lineTo(rect.right, rect.bottom - r)
    ..arcTo(
      corner(
        left: rect.right - 2 * r,
        top: rect.bottom - 2 * r,
      ),
      0,
      math.pi / 2,
      false,
    )
    ..lineTo(rect.left + r, rect.bottom)
    ..arcTo(
      corner(
        left: rect.left,
        top: rect.bottom - 2 * r,
      ),
      math.pi / 2,
      math.pi / 2,
      false,
    )
    ..lineTo(rect.left, rect.top + r)
    ..arcTo(
      corner(left: rect.left, top: rect.top),
      math.pi,
      math.pi / 2,
      false,
    )
    ..close();
}
