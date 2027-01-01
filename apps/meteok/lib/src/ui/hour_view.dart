/// The rain of the next hour.
library;

import 'package:material_ui/material_ui.dart';

import '../rain/rain_forecast.dart';
import 'headline_icon.dart';
import 'rain_icons.dart';
import 'rain_parts.dart';
import 'rain_words.dart';
import 'texts.dart';

/// The rain of [forecast]: a sentence, then the graph.
class HourView extends StatelessWidget {
  const HourView({
    super.key,
    required this.forecast,
    required this.now,
    required this.place,
    required this.sunIsUp,
  });

  final RainForecast forecast;

  final DateTime now;

  /// The name of the place, when it is known.
  final String? place;

  final bool sunIsUp;

  @override
  Widget build(BuildContext context) {
    final summary = forecast.summary(now);
    final time = headlineTime(summary);
    return ViewTop(
      graph: RainGraph(
        hours: forecast.hours,
        now: now,
        steps: forecast.bars,
      ),
      headline: Headline(
        chip: time == null
            ? null
            : InfoChip(
                icon: Icons.schedule,
                text: clock(time),
                words: context.texts.headlineTimeWords(summary, time),
              ),
        icon: HeadlineIcon(
          level: summaryLevel(summary),
          sign: summarySign(summary, sunIsUp: sunIsUp),
        ),
        text: context.texts.headline(summary, now),
      ),
      place: place,
      updated: forecast.updated,
    );
  }
}
