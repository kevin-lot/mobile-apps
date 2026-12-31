/// The views of the rain screen: see [RainView].
library;

import 'package:material_ui/material_ui.dart';

import '../rain/hourly_forecast.dart';
import '../rain/rainbow_client.dart';
import 'rain_words.dart';
import 'texts.dart';

/// A view, in the order of the bar at the bottom, and its map. The less precise
/// its forecast, the larger the map: a rain that comes later is still on it.
enum RainView {
  /// The next hour. The map: 30 minutes before and after now, about 80 km
  /// wide, where the showers go.
  now(icon: Icons.schedule, zoom: 9),

  /// The next 24 hours. The map: their middle, about 650 km wide.
  plus24(
    icon: Icons.today,
    period: .plus24,
    zoom: 6,
  ),

  /// The 24 hours after them. The map: their middle, about 1300 km wide.
  plus48(
    icon: Icons.event,
    period: .plus48,
    zoom: 5,
  );

  const RainView({
    required this.icon,
    required this.zoom,
    this.period,
  });

  /// On its button and beside the time of the map: a clock for now, a
  /// calendar for the hours that can be on another day.
  final IconData icon;

  /// Null for the next hour.
  final RainPeriod? period;

  final double zoom;

  /// On its button.
  String label(MeteokTexts texts) {
    return switch (this) {
      now => texts.viewNow,
      plus24 => texts.viewPlus24,
      plus48 => texts.viewPlus48,
    };
  }

  /// What a screen reader says of the map.
  String mapLabel(MeteokTexts texts) {
    return switch (this) {
      now => texts.rainMapNow,
      plus24 => texts.rainMapIn12Hours,
      plus48 => texts.rainMapIn36Hours,
    };
  }

  /// The times of the images of the map, at [now].
  List<DateTime> steps(DateTime now) {
    return switch (period) {
      null => rainbowSteps(now),
      final period => [period.middle(now)],
    };
  }

  /// What a screen reader says of the map of the temperature.
  String temperatureMapLabel(MeteokTexts texts) {
    return switch (this) {
      now => texts.temperatureMapNow,
      plus24 => texts.temperatureMapIn12Hours,
      plus48 => texts.temperatureMapIn36Hours,
    };
  }

  /// The [step] on the map, with its day when it can be another one.
  String timeText(
    MeteokTexts texts,
    DateTime step,
  ) {
    return period == null ? clock(step) : texts.dayClock(step);
  }
}
