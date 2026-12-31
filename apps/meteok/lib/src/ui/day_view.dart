/// The rain and the temperatures of 24 hours.
library;

import 'package:material_ui/material_ui.dart';

import '../rain/hourly_forecast.dart';
import 'headline_icon.dart';
import 'rain_icons.dart';
import 'rain_parts.dart';
import 'rain_words.dart';
import 'texts.dart';

/// The rain of [day]: a sentence, then the graph.
class DayView extends StatelessWidget {
  const DayView({
    super.key,
    required this.day,
    required this.now,
    required this.period,
    required this.place,
    required this.sunIsUp,
    required this.updated,
  });

  final DayForecast day;

  final DateTime now;

  final RainPeriod period;

  /// The name of the place, when it is known.
  final String? place;

  /// Now, not in the period: it gives the sun or the moon.
  final bool sunIsUp;

  final DateTime updated;

  @override
  Widget build(BuildContext context) {
    return ViewTop(
      graph: RainGraph(
        hours: day.hours,
        now: now,
        steps: day.steps,
      ),
      headline: Headline(
        chip: switch (day.range) {
          final range? => InfoChip(
            icon: Icons.thermostat,
            text: '${degreesText(range.lowest)} / ${degreesText(range.highest)}',
            words: context.texts.rangeWords(range),
          ),
          null => null,
        },
        icon: HeadlineIcon(
          level: day.level,
          sign: daySign(day, sunIsUp: sunIsUp),
        ),
        text: context.texts.dayHeadline(day, period, now),
      ),
      place: place,
      updated: updated,
    );
  }
}
