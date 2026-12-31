/// The colors of the temperatures on the maps: blue when cold, red when hot,
/// the same on each map and in each theme.
library;

import 'package:material_ui/material_ui.dart';

import '../rain/hourly_forecast.dart';
import 'color_scale.dart';

/// The colors at fixed degrees: the colors between them are mixed.
const temperatureStops = <ColorStop>[
  ColorStop(color: Color(0xFF3A4FC1), value: -10),
  ColorStop(color: Color(0xFF6FA8DC), value: 0),
  ColorStop(color: Color(0xFF7CC47F), value: 10),
  ColorStop(color: Color(0xFFF2CF4A), value: 20),
  ColorStop(color: Color(0xFFE8613A), value: 30),
  ColorStop(color: Color(0xFF8E2C8F), value: 40),
];

/// The color of [celsius]. Under the first stop and over the last one, their
/// colors.
Color temperatureColor(Celsius celsius) {
  return colorAt(temperatureStops, celsius.value);
}
