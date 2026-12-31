/// The colors of the maps and of the graphs: one scale for each data, with a
/// legend under each map.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'rain_icons.dart';

/// The [color] of a [value] on a scale.
extension type const ColorStop._(({Color color, double value}) _value) {
  const ColorStop({
    required Color color,
    required double value,
  }) : this._((color: color, value: value));

  Color get color {
    return _value.color;
  }

  double get value {
    return _value.value;
  }
}

/// The legend of a map: its [colors] from left to right, and [labels] under
/// them at equal distances, each in the middle of its place.
class ColorScale extends StatelessWidget {
  const ColorScale({
    super.key,
    required this.colors,
    required this.labels,
  });

  static const height = 6.0;

  final List<Color> colors;

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final style = TextTheme.of(context).labelSmall?.copyWith(color: ColorScheme.of(context).onSurfaceVariant);
    return ExcludeSemantics(
      child: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: .circular(height / 2),
              gradient: LinearGradient(colors: colors),
            ),
            child: const SizedBox(height: height, width: double.infinity),
          ),
          const SizedBox(height: 2),
          SizedBox(
            height: lineHeight(context, style),
            child: CustomMultiChildLayout(
              delegate: _Labels(labels.length),
              children: [
                for (final (i, label) in labels.indexed)
                  LayoutId(
                    id: i,
                    child: Text(label, style: style),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Each label in the middle of its place, from the left edge to the right one.
class _Labels extends MultiChildLayoutDelegate {
  _Labels(this.count);

  final int count;

  @override
  void performLayout(Size size) {
    for (var i = 0; i < count; i++) {
      final width = layoutChild(i, BoxConstraints.loose(size)).width;
      final middle = count == 1 ? 0.5 : i / (count - 1);
      positionChild(
        i,
        Offset(
          // A label wider than the legend starts at its left edge.
          (size.width * middle - width / 2).clamp(0, math.max(0, size.width - width)),
          0,
        ),
      );
    }
  }

  @override
  bool shouldRelayout(_Labels old) {
    return old.count != count;
  }
}

/// A color for each value at fixed [stops]: the colors between them are mixed.
/// Under the first stop and over the last one, their colors.
Color colorAt(
  List<ColorStop> stops,
  double value,
) {
  if (value <= stops.first.value) return stops.first.color;
  for (final (i, stop) in stops.indexed.skip(1)) {
    if (value > stop.value) continue;
    final before = stops[i - 1];
    final part = (value - before.value) / (stop.value - before.value);
    return Color.lerp(before.color, stop.color, part) ?? stop.color;
  }
  return stops.last.color;
}
