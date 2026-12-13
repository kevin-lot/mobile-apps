/// The views of the rain screen: see [RainView].
library;

import 'package:material_ui/material_ui.dart';

import '../rain/arome.dart';
import '../rain/hourly_forecast.dart';
import 'rain_words.dart';

/// A view, in the order of the bar at the bottom, and its map. The less precise
/// its forecast, the larger the map: a rain that comes later is still on it.
enum RainView {
  /// The next hour. The map: 45 minutes before and after now, about 80 km
  /// wide, where the showers go.
  now(
    icon: Icons.schedule,
    label: 'Now',
    mapLabel: 'Map of the rain around you',
    model: .aromePi,
    zoom: 9,
  ),

  /// The next 24 hours. The map: their middle, about 650 km wide.
  plus24(
    icon: Icons.today,
    label: '+24 h',
    mapLabel: 'Map of the rain in 12 hours',
    model: .arome,
    period: .plus24,
    zoom: 6,
  ),

  /// The 24 hours after them. The map: their middle, about 1300 km wide.
  plus48(
    icon: Icons.event,
    label: '+48 h',
    mapLabel: 'Map of the rain in 36 hours',
    model: .arome,
    period: .plus48,
    zoom: 5,
  );

  const RainView({
    required this.icon,
    required this.label,
    required this.mapLabel,
    required this.model,
    required this.zoom,
    this.period,
  });

  /// On its button and beside the time of the map: a clock for now, a
  /// calendar for the hours that can be on another day.
  final IconData icon;

  /// On its button.
  final String label;

  /// What a screen reader says of the map.
  final String mapLabel;

  final AromeModel model;

  /// Null for the next hour.
  final RainPeriod? period;

  final double zoom;

  /// The times of the images of the map, at [now].
  List<DateTime> steps(DateTime now) => switch (period) {
    null => aromePiSteps(now),
    final period => [period.middle(now)],
  };

  /// The [step] on the map, with its day when it can be another one.
  String timeText(DateTime step) =>
      period == null ? clock(step) : dayClock(step);
}
