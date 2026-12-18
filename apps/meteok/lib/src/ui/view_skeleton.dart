/// The top of a view while its data loads: a graph that moves, at the place of
/// the real one.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/motion.dart';

import 'headline_icon.dart';
import 'rain_parts.dart';

/// The shape of a graph: bars for the rain, a line for the temperature.
enum GraphShape { bars, line }

/// A [ViewTop] with no data: the place of each part, and a gray graph of
/// [shape] that moves. Without animations, it does not move.
class ViewSkeleton extends StatelessWidget {
  const ViewSkeleton({super.key, required this.shape});

  final GraphShape shape;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Loading',
    child: ExcludeSemantics(
      child: ViewTop(
        graph: RainGraph(
          bars: [Expanded(child: _MovingGraph(shape: shape))],
          times: const [],
          words: null,
        ),
        headline: const Headline(
          icon: SizedBox.square(dimension: HeadlineIcon.size),
          text: '',
        ),
        place: null,
        updated: null,
      ),
    ),
  );
}

class _GraphPainter extends CustomPainter {
  _GraphPainter({required this.color, required this.shape, required this.time})
    : super(repaint: time);

  static const _bars = 12;

  final Color color;

  final GraphShape shape;

  /// From 0 to 1, again and again.
  final Animation<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    // A wave that goes from the left to the right.
    double wave(double x) =>
        0.5 + 0.5 * math.sin(2 * math.pi * (x - time.value));
    final paint = Paint()..color = color;
    switch (shape) {
      case GraphShape.bars:
        final width = size.width / _bars;
        for (var i = 0; i < _bars; i++) {
          final height = size.height * (0.2 + 0.6 * wave(i / _bars));
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                i * width + 1,
                size.height - height,
                width - 2,
                height,
              ),
              const Radius.circular(4),
            ),
            paint,
          );
        }
      case GraphShape.line:
        final path = Path();
        for (var x = 0.0; x <= size.width; x += 4) {
          final y = size.height * (0.8 - 0.6 * wave(x / size.width));
          if (x == 0) path.moveTo(x, y);
          if (x > 0) path.lineTo(x, y);
        }
        canvas.drawPath(
          path,
          paint
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke,
        );
    }
  }

  @override
  bool shouldRepaint(_GraphPainter old) =>
      old.color != color || old.shape != shape || old.time != time;
}

class _MovingGraph extends StatefulWidget {
  const _MovingGraph({required this.shape});

  final GraphShape shape;

  @override
  State<_MovingGraph> createState() => _MovingGraphState();
}

class _MovingGraphState extends State<_MovingGraph>
    with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    duration: const Duration(milliseconds: 1600),
    vsync: this,
  );

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GraphPainter(
      color: ColorScheme.of(context).surfaceContainerHighest,
      shape: widget.shape,
      time: _time,
    ),
    size: Size.infinite,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (animationsOff(context)) {
      _time.stop();
      return;
    }
    if (!_time.isAnimating) _time.repeat();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }
}
