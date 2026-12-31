/// The parts that the views of the rain and of the temperature share.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../rain/graph_hours.dart';
import '../rain/rain_forecast.dart';
import 'headline_icon.dart';
import 'place_menu.dart';
import 'rain_colors.dart';
import 'rain_icons.dart';
import 'rain_words.dart';
import 'texts.dart';

/// A graph and the times under it, the same for the rain and the temperature.
/// A screen reader gets [words] in their place.
class GraphFrame extends StatelessWidget {
  const GraphFrame({
    super.key,
    required this.graph,
    required this.hours,
    required this.words,
  });

  static const height = 120.0;

  final Widget graph;

  /// Null while the forecast loads: no time under the graph.
  final GraphHours? hours;

  final String? words;

  @override
  Widget build(BuildContext context) {
    final style = TextTheme.of(context).labelMedium?.copyWith(color: ColorScheme.of(context).onSurfaceVariant);
    return Semantics(
      container: true,
      label: words,
      child: ExcludeSemantics(
        child: Column(
          children: [
            SizedBox(height: height, child: graph),
            const SizedBox(height: 6),
            SizedBox(
              height: lineHeight(context, style),
              child: DefaultTextStyle.merge(
                style: style,
                child: switch (hours) {
                  final hours? => _Times(hours),
                  null => const SizedBox.shrink(),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the user reads first: an icon, a sentence and a fact beside it. Its
/// height is the same for each sentence, with or without the chip.
class Headline extends StatelessWidget {
  const Headline({
    super.key,
    required this.icon,
    required this.text,
    this.chip,
  });

  final InfoChip? chip;

  /// A [HeadlineIcon], or an icon of its size.
  final Widget icon;

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = TextTheme.of(context).headlineMedium;
    return SizedBox(
      // Android makes a small text grow more: the chip can be the highest.
      height: [
        HeadlineIcon.size,
        lineHeight(context, style),
        InfoChip.heightOf(context),
      ].reduce(math.max),
      // A screen reader says the sentence and its time together.
      child: MergeSemantics(
        child: Row(
          children: [
            icon,
            const SizedBox(width: 12),
            Expanded(
              child: FittedBox(
                alignment: .centerLeft,
                fit: .scaleDown,
                child: Text(text, style: style),
              ),
            ),
            if (chip case final chip?) ...[const SizedBox(width: 8), chip],
          ],
        ),
      ),
    );
  }
}

/// The name of the place, when it is known, and the time of its forecast. A tap
/// on the name opens the menu of the places.
class PlaceLine extends StatelessWidget {
  const PlaceLine({
    super.key,
    required this.place,
    required this.updated,
  });

  /// Above and below the name: a finger finds it.
  static const _padding = 4.0;

  final String? place;

  /// No time while the forecast loads: the line keeps its height.
  final DateTime? updated;

  @override
  Widget build(BuildContext context) {
    final color = ColorScheme.of(context).onSurfaceVariant;
    final style = TextTheme.of(context).labelLarge?.copyWith(color: color);
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: .centerLeft,
            child: switch (place) {
              final place? => Tooltip(
                message: context.texts.changePlace,
                child: InkWell(
                  borderRadius: const .all(.circular(8)),
                  onTap: () => unawaited(choosePlace(context)),
                  child: Padding(
                    padding: const .symmetric(vertical: _padding),
                    child: Row(
                      mainAxisSize: .min,
                      children: [
                        Icon(
                          Icons.place_outlined,
                          color: color,
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            place,
                            overflow: .ellipsis,
                            style: style,
                          ),
                        ),
                        Icon(
                          Icons.arrow_drop_down,
                          color: color,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // The same height as a name.
              null => Padding(
                padding: const .symmetric(vertical: _padding),
                child: Text('', style: style),
              ),
            },
          ),
        ),
        Text(
          switch (updated) {
            final updated? => context.texts.updated(time: clock(updated)),
            null => '',
          },
          style: style,
        ),
      ],
    );
  }
}

/// One step: a slot that the rain fills from the bottom. The stronger the
/// rain, the higher it is, in the color of the map. A dry slot is empty.
class RainBar extends StatelessWidget {
  const RainBar({
    super.key,
    required this.level,
    required this.past,
  });

  static const _corners = BorderRadius.all(.circular(4));

  final RainLevel level;

  final bool past;

  double get _part {
    return switch (level) {
      RainLevel.dry => 0,
      RainLevel.heavy => 1,
      RainLevel.light => 0.35,
      RainLevel.moderate => 0.65,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    Color paler(Color color) {
      return past ? color.withValues(alpha: 0.35) : color;
    }

    return Padding(
      padding: const .symmetric(horizontal: 1),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: _corners,
          color: paler(colors.surfaceContainerHigh),
        ),
        child: AnimatedFractionallySizedBox(
          alignment: .bottomCenter,
          duration: const Duration(milliseconds: 300),
          heightFactor: _part,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: _corners,
              color: paler(rainLevelColor(level)),
            ),
          ),
        ),
      ),
    );
  }
}

/// The rain of [steps], one bar for each: its width is the length of its step.
/// The time that the source does not give stays free.
class RainGraph extends StatelessWidget {
  const RainGraph({
    super.key,
    required this.hours,
    required this.now,
    required this.steps,
  });

  static const barHeight = GraphFrame.height;

  final GraphHours hours;

  final DateTime now;

  /// In the order of time.
  final List<RainStep> steps;

  @override
  Widget build(BuildContext context) {
    return GraphFrame(
      graph: Row(
        crossAxisAlignment: .stretch,
        children: _bars(),
      ),
      hours: hours,
      words: steps.isEmpty ? null : context.texts.timelineWords(steps),
    );
  }

  List<Widget> _bars() {
    final bars = <Widget>[];
    var known = hours.start;
    void gapTo(DateTime time) {
      final gap = time.difference(known).inMinutes;
      if (gap > 0) bars.add(Spacer(flex: gap));
    }

    for (final step in steps) {
      gapTo(step.start);
      bars.add(
        Expanded(
          flex: math.max(1, step.length.inMinutes),
          child: RainBar(
            level: step.level,
            past: !step.end.isAfter(now),
          ),
        ),
      );
      known = step.end;
    }
    gapTo(hours.end);
    return bars;
  }
}

/// The top of each view, rain or temperature: where, the headline, then the
/// graph. The maps under it are at the same place in each view.
class ViewTop extends StatelessWidget {
  const ViewTop({
    super.key,
    required this.graph,
    required this.headline,
    required this.place,
    required this.updated,
  });

  static const gap = 32.0;

  final Widget graph;

  final Headline headline;

  /// The name of the place, when it is known.
  final String? place;

  /// Null while the forecast loads.
  final DateTime? updated;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        PlaceLine(place: place, updated: updated),
        const SizedBox(height: gap),
        headline,
        const SizedBox(height: gap),
        graph,
      ],
    );
  }
}

/// The times of [hours], each one at its place under the graph. The first and
/// the last one stay in its width.
class _Times extends StatelessWidget {
  const _Times(this.hours);

  final GraphHours hours;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final places = [
          for (final time in hours.times) width * hours.placeOf(time),
        ];
        return Stack(
          children: [
            for (final (i, time) in hours.times.indexed)
              Positioned.fromRect(
                rect: _slot(i, places, Size(width, box.maxHeight)),
                child: Align(
                  alignment: switch (i) {
                    0 => .topLeft,
                    _ when i == places.length - 1 => .topRight,
                    _ => .topCenter,
                  },
                  // A large text must not go over its neighbours.
                  child: FittedBox(fit: .scaleDown, child: Text(clock(time))),
                ),
              ),
          ],
        );
      },
    );
  }

  /// The space of the time [i] of [places]: to the middle of the nearest time
  /// on each side.
  Rect _slot(
    int i,
    List<double> places,
    Size size,
  ) {
    final place = places[i];
    final before = i == 0 ? null : (place - places[i - 1]) / 2;
    final after = i == places.length - 1 ? null : (places[i + 1] - place) / 2;
    return switch ((before, after)) {
      (null, null) => Offset.zero & size,
      (null, final after?) => .fromLTRB(0, 0, after, size.height),
      (final before?, null) => .fromLTRB(
        place - before,
        0,
        size.width,
        size.height,
      ),
      (final before?, final after?) => .fromCenter(
        center: Offset(place, size.height / 2),
        height: size.height,
        width: math.min(before, after) * 2,
      ),
    };
  }
}
