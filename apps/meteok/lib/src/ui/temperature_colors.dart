/// The colors of the temperatures on the maps: blue when cold, red when hot,
/// the same on each map and in each theme.
library;

import 'package:material_ui/material_ui.dart';

import 'color_scale.dart';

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
Color temperatureColor(double celsius) => colorAt(temperatureStops, celsius);
