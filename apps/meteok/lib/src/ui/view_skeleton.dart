/// A view while its data loads: a graph and a map that move, at the place of
/// the real ones.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/motion.dart';

import 'headline_icon.dart';
import 'rain_parts.dart';
import 'texts.dart';

/// The shape of a graph: bars for the rain, a line for the temperature.
enum GraphShape { bars, line }

/// A map with no data: a light wave goes over it, at the speed of the graph.
/// Without animations, it does not move.
class MapSkeleton extends StatelessWidget {
  const MapSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return _Moving(
      painter: (time) => _MapPainter(
        color: colors.surfaceContainer,
        time: time,
        wave: colors.surfaceContainerHighest,
      ),
    );
  }
}

/// A [ViewTop] with no data: the place of each part, and a gray graph of
/// [shape] that moves. Without animations, it does not move.
class ViewSkeleton extends StatelessWidget {
  const ViewSkeleton({
    super.key,
    required this.shape,
  });

  final GraphShape shape;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: context.texts.loading,
      child: ExcludeSemantics(
        child: ViewTop(
          graph: GraphFrame(
            graph: _Moving(
              painter: (time) => _GraphPainter(
                color: ColorScheme.of(context).surfaceContainerHighest,
                shape: shape,
                time: time,
              ),
            ),
            hours: null,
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
}

class _GraphPainter extends CustomPainter {
  _GraphPainter({
    required this.color,
    required this.shape,
    required this.time,
  }) : super(repaint: time);

  static const _bars = 12;

  final Color color;

  final GraphShape shape;

  /// From 0 to 1, again and again.
  final Animation<double> time;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    // A wave that goes from the left to the right.
    double wave(double x) {
      return 0.5 + 0.5 * math.sin(2 * math.pi * (x - time.value));
    }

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
  bool shouldRepaint(_GraphPainter old) {
    return old.color != color || old.shape != shape || old.time != time;
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.color,
    required this.time,
    required this.wave,
  }) : super(repaint: time);

  final Color color;

  /// From 0 to 1, again and again.
  final Animation<double> time;

  /// The color of the top of the wave.
  final Color wave;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final rect = Offset.zero & size;
    final gradient = LinearGradient(
      colors: [color, wave, color],
      tileMode: TileMode.repeated,
    );
    final from = rect.shift(Offset(size.width * time.value, 0));
    canvas.drawRect(
      rect,
      Paint()..shader = gradient.createShader(from),
    );
  }

  @override
  bool shouldRepaint(_MapPainter old) {
    return old.color != color || old.time != time || old.wave != wave;
  }
}

/// A [painter] that gets a time from 0 to 1, again and again.
class _Moving extends StatefulWidget {
  const _Moving({required this.painter});

  final CustomPainter Function(Animation<double> time) painter;

  @override
  State<_Moving> createState() {
    return _MovingState();
  }
}

class _MovingState extends State<_Moving> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    duration: const Duration(milliseconds: 1600),
    vsync: this,
  );

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: widget.painter(_time),
      size: Size.infinite,
    );
  }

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
