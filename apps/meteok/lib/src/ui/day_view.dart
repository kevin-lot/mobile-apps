/// The rain and the temperatures of 24 hours.
library;

import 'package:material_ui/material_ui.dart';

import '../rain/hourly_forecast.dart';
import 'headline_icon.dart';
import 'rain_icons.dart';
import 'rain_parts.dart';
import 'rain_words.dart';

/// The graph of the 24 hours of [day].
class DayTimeline extends StatelessWidget {
  const DayTimeline({super.key, required this.day});

  final DayForecast day;

  @override
  Widget build(BuildContext context) => RainGraph(
    bars: _bars(),
    times: _times(),
    words: day.steps.isEmpty ? null : timelineWords(day.steps),
  );

  /// A bar for each step. The hours that the source does not give keep
  /// their place.
  List<Widget> _bars() {
    final bars = <Widget>[];
    var known = day.start;
    void gapTo(DateTime time) {
      final gap = time.difference(known).inMinutes;
      if (gap > 0) bars.add(Spacer(flex: gap));
    }

    for (final step in day.steps) {
      gapTo(step.start);
      bars.add(
        Expanded(
          flex: step.length.inMinutes,
          child: RainBar(level: step.level, past: false),
        ),
      );
      known = step.end;
    }
    gapTo(day.end);
    return bars;
  }

  /// A time each 6 hours, under its bar: its part of the width goes to the
  /// middle of the time before the next one.
  List<Widget> _times() {
    const last = 4;
    return [
      for (var i = 0; i <= last; i++)
        Expanded(
          flex: i == 0 || i == last ? 1 : 2,
          child: Align(
            alignment: switch (i) {
              0 => .topLeft,
              last => .topRight,
              _ => .topCenter,
            },
            // A large text must not go over its neighbours.
            child: FittedBox(
              fit: .scaleDown,
              child: Text(clock(day.start.add(Duration(hours: 6 * i)))),
            ),
          ),
        ),
    ];
  }
}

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
    return Column(
      crossAxisAlignment: .start,
      children: [
        PlaceLine(place: place, updated: updated),
        const SizedBox(height: 32),
        Headline(
          chip: switch (day.range) {
            final range? => InfoChip(
              icon: Icons.thermostat,
              text: '${degrees(range.lowest)} / ${degrees(range.highest)}',
              words: rangeWords(range),
            ),
            null => null,
          },
          level: day.level,
          sign: daySign(day, sunIsUp: sunIsUp),
          text: dayHeadline(day, period, now),
        ),
        const SizedBox(height: 32),
        DayTimeline(day: day),
      ],
    );
  }
}
