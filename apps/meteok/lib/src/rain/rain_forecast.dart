/// The rain of the next hour at one place, and what it means for the user.
library;

import 'dart:math' as math;

import 'graph_hours.dart';

/// The strength of a rain, in mm for each hour.
extension type const RainRate(double value) {}

/// What the user must know first: when the rain starts or stops.
sealed class RainSummary {
  const RainSummary();
}

/// The strength of the rain in a step, weakest first: the summary compares
/// the levels by their index.
enum RainLevel {
  dry,
  light,
  moderate,
  heavy;

  bool get isWet {
    return this != dry;
  }

  /// The stronger of this level and [other].
  RainLevel stronger(RainLevel other) {
    return index >= other.index ? this : other;
  }
}

/// No step of the forecast is still to come: it must be updated.
final class ForecastEnded extends RainSummary {
  const ForecastEnded();
}

/// No rain until [until], the end of the forecast.
final class NoRain extends RainSummary {
  const NoRain({required this.until});

  final DateTime until;
}

/// It rains now. [stops] is null when the rain lasts to [until], the end of
/// the forecast.
final class RainNow extends RainSummary {
  const RainNow({
    required this.level,
    required this.until,
    this.stops,
  });

  final RainLevel level;

  final DateTime? stops;

  final DateTime until;
}

/// The rain starts at [starts]. [level] is the strongest level of this
/// rain. [stops] is null when it lasts to the end of the forecast.
final class RainSoon extends RainSummary {
  const RainSoon({
    required this.level,
    required this.starts,
    this.stops,
  });

  final RainLevel level;

  final DateTime starts;

  final DateTime? stops;
}

/// The forecast of the next hour at a place.
class RainForecast {
  const RainForecast({
    required this.steps,
    required this.updated,
    this.minutes = const [],
  });

  /// All the minutes that the source gives, also after the next hour.
  final List<RainStep> minutes;

  /// The steps in the order of time, without a gap.
  final List<RainStep> steps;

  /// The time of the data of the forecast.
  final DateTime updated;

  /// The steps by 5, for the graph: one for each minute would be too thin. The
  /// strongest level stays, so that a short shower shows.
  List<RainStep> get bars {
    return [
      for (var i = 0; i < steps.length; i += 5) _joined(steps.sublist(i, math.min(i + 5, steps.length))),
    ];
  }

  /// The hours of the graph, with only its start and its end: it is short.
  GraphHours get hours {
    final start = steps.first.start;
    final end = steps.last.end;
    return GraphHours(
      end: end,
      start: start,
      times: [start, end],
    );
  }

  /// The summary at [now]: the steps that ended before [now] are ignored.
  RainSummary summary(DateTime now) {
    final ahead = [
      for (final step in steps)
        if (step.end.isAfter(now)) step,
    ];
    if (ahead.isEmpty) return const ForecastEnded();
    final firstWet = ahead.indexWhere((step) => step.level.isWet);
    if (firstWet == -1) return NoRain(until: ahead.last.end);
    final dryAfter = ahead.indexWhere((step) => !step.level.isWet, firstWet);
    final stops = dryAfter == -1 ? null : ahead[dryAfter].start;
    if (firstWet == 0 && !ahead.first.start.isAfter(now)) {
      return RainNow(
        level: ahead.first.level,
        stops: stops,
        until: ahead.last.end,
      );
    }
    final rain = ahead.sublist(
      firstWet,
      dryAfter == -1 ? null : dryAfter,
    );
    return RainSoon(
      level: rain.map((step) => step.level).reduce((a, b) => a.stronger(b)),
      starts: ahead[firstWet].start,
      stops: stops,
    );
  }

  RainStep _joined(List<RainStep> group) {
    return RainStep(
      end: group.last.end,
      level: group.map((step) => step.level).reduce((a, b) => a.stronger(b)),
      start: group.first.start,
    );
  }
}

/// The rain from [start] to [end].
class RainStep {
  const RainStep({
    required this.end,
    required this.level,
    required this.start,
  });

  final DateTime end;

  final RainLevel level;

  final DateTime start;

  Duration get length {
    return end.difference(start);
  }
}
