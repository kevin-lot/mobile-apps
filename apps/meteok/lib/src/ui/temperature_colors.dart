/// The colors of the temperatures on the maps: blue when cold, red when hot,
/// the same on each map and in each theme.
library;

import 'package:material_ui/material_ui.dart';

/// The colors at fixed degrees: the colors between them are mixed.
const temperatureStops = <(double, Color)>[
  (-10, Color(0xFF3A4FC1)),
  (0, Color(0xFF6FA8DC)),
  (10, Color(0xFF7CC47F)),
  (20, Color(0xFFF2CF4A)),
  (30, Color(0xFFE8613A)),
  (40, Color(0xFF8E2C8F)),
];

/// The color of [celsius]. Under the first stop and over the last one, their
/// colors.
Color temperatureColor(double celsius) {
  final (first, firstColor) = temperatureStops.first;
  if (celsius <= first) return firstColor;
  for (final (i, (degrees, color)) in temperatureStops.indexed.skip(1)) {
    if (celsius > degrees) continue;
    final (before, beforeColor) = temperatureStops[i - 1];
    return Color.lerp(
      beforeColor,
      color,
      (celsius - before) / (degrees - before),
    )!;
  }
  return temperatureStops.last.$2;
}
