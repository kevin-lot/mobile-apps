/// The views of the temperature: a headline, a graph, then a map.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../rain/graph_hours.dart';
import '../rain/hourly_forecast.dart';
import 'headline_icon.dart';
import 'rain_parts.dart';
import 'rain_words.dart';
import 'temperature_colors.dart';
import 'texts.dart';

/// The temperatures of [steps] as a line, with its [hours] under it. It has the
/// height of the graph of the rain.
class TemperatureGraph extends StatelessWidget {
  const TemperatureGraph({
    super.key,
    required this.hours,
    required this.steps,
  });

  final GraphHours hours;

  final List<Temperature> steps;

  @override
  Widget build(BuildContext context) {
    final style = TextTheme.of(context).labelMedium?.copyWith(color: ColorScheme.of(context).onSurface);
    return GraphFrame(
      graph: CustomPaint(
        painter: _LinePainter(hours: hours, label: style, steps: steps),
        size: Size.infinite,
      ),
      hours: hours,
      words: steps.isEmpty ? null : temperatureWords(context.texts, steps),
    );
  }
}

/// The view of the temperature, above its map: where, the headline, then the
/// graph.
class TemperatureView extends StatelessWidget {
  const TemperatureView({
    super.key,
    required this.headline,
    required this.hours,
    required this.place,
    required this.steps,
    required this.updated,
  });

  final String headline;

  final GraphHours hours;

  /// The name of the place, when it is known.
  final String? place;

  final List<Temperature> steps;

  final DateTime updated;

  @override
  Widget build(BuildContext context) {
    return ViewTop(
      graph: TemperatureGraph(hours: hours, steps: steps),
      headline: Headline(
        icon: SizedBox.square(
          dimension: HeadlineIcon.size,
          child: FittedBox(
            child: Icon(
              Icons.thermostat,
              color: ColorScheme.of(context).primary,
            ),
          ),
        ),
        text: headline,
      ),
      place: place,
      updated: updated,
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.hours,
    required this.label,
    required this.steps,
  });

  final GraphHours hours;

  final TextStyle? label;

  final List<Temperature> steps;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    if (steps.isEmpty) return;
    final values = [for (final Temperature(:value) in steps) value.value];
    final lowest = values.reduce(math.min);
    final highest = values.reduce(math.max);
    // Room for the labels above the highest and under the lowest.
    final labelHeight = (label?.fontSize ?? 12) * 1.6;
    final top = labelHeight;
    final bottom = size.height - labelHeight;
    // A flat line is in the middle, and a small change stays small.
    final span = math.max(highest - lowest, 4);
    final middle = (highest + lowest) / 2;
    Offset at(Temperature step) {
      return Offset(
        size.width * hours.placeOf(step.time),
        top + (bottom - top) * (0.5 - (step.value.value - middle) / span),
      );
    }

    final points = [for (final step in steps) at(step)];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    // From the bottom to the top: the colors of the degrees at each height.
    final heights = [for (var i = 0; i <= 8; i++) i / 8];
    final line = ui.Gradient.linear(
      Offset(0, bottom),
      Offset(0, top),
      [
        for (final part in heights) temperatureColor(Celsius(middle + span * (part - 0.5))),
      ],
      heights,
    );
    canvas
      ..drawPath(
        Path.from(path)
          ..lineTo(points.last.dx, size.height)
          ..lineTo(points.first.dx, size.height)
          ..close(),
        // The shader keeps the alpha of the color: a pale area.
        Paint()
          ..color = const Color.fromRGBO(0, 0, 0, 0.12)
          ..shader = line,
      )
      ..drawPath(
        path,
        Paint()
          ..shader = line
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
      canvas.drawCircle(
        point,
        4,
        Paint()..color = temperatureColor(step.value),
      );
      final text = TextPainter(
        text: TextSpan(
          style: label,
          text: degreesText(step.value),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final below = step.value.value == lowest && steps.length > 6;
      final x = (point.dx - text.width / 2).clamp(0, size.width - text.width);
      final y = below ? point.dy + 6 : point.dy - 6 - text.height;
      text
        ..paint(canvas, Offset(x.toDouble(), y))
        ..dispose();
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) {
    return old.steps != steps || old.label != label;
  }
}

/// The words of [temperatures] for a screen reader.
String temperatureWords(
  MeteokTexts texts,
  List<Temperature> temperatures,
) {
  final values = [for (final Temperature(:value) in temperatures) value.value];
  final lowest = values.reduce(math.min).round();
  final highest = values.reduce(math.max).round();
  return lowest == highest ? texts.degrees(count: lowest) : texts.degreesRange(highest: highest, lowest: lowest);
}
