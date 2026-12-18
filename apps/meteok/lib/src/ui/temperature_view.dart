/// The views of the temperature: a headline, a graph, then a map.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../rain/hourly_forecast.dart';
import 'headline_icon.dart';
import 'rain_icons.dart';
import 'rain_parts.dart';
import 'rain_words.dart';

/// The words of [temperatures] for a screen reader.
String temperatureWords(List<Temperature> temperatures) {
  final values = [for (final (time: _, :value) in temperatures) value];
  final lowest = values.reduce(math.min).round();
  final highest = values.reduce(math.max).round();
  return lowest == highest
      ? '$lowest degrees'
      : 'from $lowest to $highest degrees';
}

/// The temperatures of [steps] as a line, at the height of the graph of the
/// rain, with the times under it. [times] gives the times to write.
class TemperatureGraph extends StatelessWidget {
  const TemperatureGraph({
    super.key,
    required this.end,
    required this.start,
    required this.steps,
    required this.times,
  });

  final DateTime end;

  final DateTime start;

  final List<Temperature> steps;

  final List<DateTime> times;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final style = TextTheme.of(context).labelMedium!
        .copyWith(color: colors.onSurfaceVariant);
    return Semantics(
      container: true,
      label: steps.isEmpty ? null : temperatureWords(steps),
      child: ExcludeSemantics(
        child: Column(
          children: [
            SizedBox(
              height: RainGraph.barHeight,
              child: CustomPaint(
                painter: _LinePainter(
                  end: end,
                  label: style.copyWith(color: colors.onSurface),
                  line: colors.primary,
                  start: start,
                  steps: steps,
                ),
                size: Size.infinite,
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: lineHeight(context, style),
              child: DefaultTextStyle(
                style: style,
                child: Row(
                  mainAxisAlignment: .spaceBetween,
                  children: [
                    for (final time in times)
                      FittedBox(fit: .scaleDown, child: Text(clock(time))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The headline of the temperature: the one of now, or the lowest and the
/// highest of a period.
class TemperatureHeadline extends StatelessWidget {
  const TemperatureHeadline({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = TextTheme.of(context).headlineMedium!;
    return SizedBox(
      height: math.max(HeadlineIcon.size, lineHeight(context, style)),
      child: Row(
        children: [
          SizedBox.square(
            dimension: HeadlineIcon.size,
            child: FittedBox(
              child: Icon(
                Icons.thermostat,
                color: ColorScheme.of(context).primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FittedBox(
              alignment: .centerLeft,
              fit: .scaleDown,
              child: Text(text, style: style),
            ),
          ),
        ],
      ),
    );
  }
}

/// The view of the temperature, above its map: where, the headline, then the
/// graph.
class TemperatureView extends StatelessWidget {
  const TemperatureView({
    super.key,
    required this.end,
    required this.headline,
    required this.place,
    required this.start,
    required this.steps,
    required this.times,
    required this.updated,
  });

  final DateTime end;

  final String headline;

  /// The name of the place, when it is known.
  final String? place;

  final DateTime start;

  final List<Temperature> steps;

  final List<DateTime> times;

  final DateTime updated;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    children: [
      PlaceLine(place: place, updated: updated),
      const SizedBox(height: 24),
      TemperatureHeadline(text: headline),
      const SizedBox(height: 24),
      TemperatureGraph(end: end, start: start, steps: steps, times: times),
    ],
  );
}

class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.end,
    required this.label,
    required this.line,
    required this.start,
    required this.steps,
  });

  final DateTime end;

  final TextStyle label;

  final Color line;

  final DateTime start;

  final List<Temperature> steps;

  @override
  void paint(Canvas canvas, Size size) {
    if (steps.isEmpty) return;
    final values = [for (final (time: _, :value) in steps) value];
    final lowest = values.reduce(math.min);
    final highest = values.reduce(math.max);
    // Room for the labels above the highest and under the lowest.
    final labelHeight = (label.fontSize ?? 12) * 1.6;
    final top = labelHeight;
    final bottom = size.height - labelHeight;
    // A flat line is in the middle, and a small change stays small.
    final span = math.max(highest - lowest, 4);
    final middle = (highest + lowest) / 2;
    final length = end.difference(start).inMinutes;
    Offset at(Temperature step) => Offset(
      size.width * step.time.difference(start).inMinutes / length,
      top + (bottom - top) * (0.5 - (step.value - middle) / span),
    );
    final points = [for (final step in steps) at(step)];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    canvas
      ..drawPath(
        Path.from(path)
          ..lineTo(points.last.dx, size.height)
          ..lineTo(points.first.dx, size.height)
          ..close(),
        Paint()..color = line.withValues(alpha: 0.12),
      )
      ..drawPath(
        path,
        Paint()
          ..color = line
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke,
      );
    // Few points: each one has its value. Many: the highest and the lowest.
    final labelled = steps.length <= 6
        ? steps.indexed
        : {
            values.indexOf(highest),
            values.indexOf(lowest),
          }.map((i) => (i, steps[i]));
    for (final (i, step) in labelled) {
      final point = points[i];
      canvas.drawCircle(point, 4, Paint()..color = line);
      final text = TextPainter(
        text: TextSpan(text: degrees(step.value), style: label),
        textDirection: TextDirection.ltr,
      )..layout();
      final below = step.value == lowest && steps.length > 6;
      final x = (point.dx - text.width / 2).clamp(0, size.width - text.width);
      final y = below ? point.dy + 6 : point.dy - 6 - text.height;
      text
        ..paint(canvas, Offset(x.toDouble(), y))
        ..dispose();
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.steps != steps || old.line != line || old.label != label;
}
