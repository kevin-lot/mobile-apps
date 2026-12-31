/// The words of the views: the headlines, the lines under them, the problems.
library;

import 'dart:math' as math;

import 'package:shared_http/status_code.dart';

import '../place.dart';
import '../rain/hourly_forecast.dart';
import '../rain/rain_forecast.dart';
import '../rain/source_failure.dart';
import 'texts.dart';

/// The sentences that depend on the weather or on a problem.
extension RainWords on MeteokTexts {
  /// The local day and time of [time], as "Sun 10:00".
  String dayClock(DateTime time) {
    return dayTime(day: time.toLocal(), time: clock(time));
  }

  /// The sentence of a day that the user reads first: when the rain starts.
  String dayHeadline(
    DayForecast day,
    RainPeriod period,
    DateTime now,
  ) {
    if (day.steps.isEmpty) return noForecastYet;
    final rain = day.steps.where((step) => step.level.isWet).firstOrNull;
    if (rain != null) {
      return rain.start.isAfter(now)
          ? rainInHours(
              hours: _hours(
                rain.start.difference(now),
              ),
            )
          : rainThisHour;
    }
    // An hour that is not known is not a dry hour.
    if (!day.complete) return someHoursMissing;
    return switch (period) {
      // Not always 24: the period starts at the hour of now.
      RainPeriod.plus24 => noRainForHours(
        hours: _hours(
          day.hours.end.difference(now),
        ),
      ),
      // With no time: the first 24 hours can have rain.
      RainPeriod.plus48 => noRain,
    };
  }

  /// The sentence that the user reads first: when the rain starts or stops.
  /// [headlineTime] gives the time of this change.
  String headline(
    RainSummary summary,
    DateTime now,
  ) {
    return switch (summary) {
      ForecastEnded() => updating,
      NoRain(:final until) => noRainForMinutes(minutes: _minutes(until.difference(now))),
      RainNow(stops: final stops?) => rainStopsInMinutes(minutes: _minutes(stops.difference(now))),
      RainNow(:final until) => rainForMinutes(minutes: _minutes(until.difference(now))),
      RainSoon(:final starts) => rainInMinutes(
        minutes: _minutes(
          starts.difference(now),
        ),
      ),
    };
  }

  /// [headlineTime] for a screen reader: a time to the end, or the time of a
  /// change.
  String headlineTimeWords(
    RainSummary summary,
    DateTime time,
  ) {
    return switch (summary) {
      NoRain() || RainNow(stops: null) => timeUntil(time: clock(time)),
      _ => timeAt(time: clock(time)),
    };
  }

  /// [level] for a screen reader.
  String levelName(RainLevel level) {
    return switch (level) {
      RainLevel.dry => dry,
      RainLevel.heavy => heavyRain,
      RainLevel.light => lightRain,
      RainLevel.moderate => moderateRain,
    };
  }

  /// The problem of [error] for the user: what happened, then what to do.
  String problem(Object error) {
    return switch (error) {
      final LocationFailure failure => _locationProblem(failure),
      final SourceFailure failure => _sourceProblem(failure),
      _ => noForecast,
    };
  }

  /// The temperatures of a period for a screen reader.
  String rangeWords(TemperatureRange range) {
    return degreesRange(
      highest: range.highest.value.round(),
      lowest: range.lowest.value.round(),
    );
  }

  /// [rate] in mm/h, with no unit: one decimal under 1.
  String rateText(RainRate rate) {
    return rate.value < 1 ? this.rate(rate: rate.value) : '${rate.value.round()}';
  }

  /// The rain of [steps] for a screen reader: one part for each change.
  String timelineWords(List<RainStep> steps) {
    final parts = <String>[];
    for (final (i, step) in steps.indexed) {
      final next = i + 1 == steps.length ? null : steps[i + 1];
      final gap = next != null && next.start.isAfter(step.end);
      if (!gap && next?.level == step.level) continue;
      parts.add(
        levelUntil(
          level: levelName(step.level),
          time: clock(step.end),
        ),
      );
      if (gap) parts.add(notKnownUntil(time: clock(next.start)));
    }
    return rainFrom(
      parts: parts.join(', '),
      time: clock(steps.first.start),
    );
  }

  String _locationProblem(LocationFailure failure) {
    return switch (failure) {
      LocationOff() => locationOff,
      LocationRefused() => locationNeeded,
      NoPosition() => noPosition,
    };
  }

  String _sourceProblem(SourceFailure failure) {
    return switch (failure) {
      BadStatus(statusCode: StatusCode.tooManyRequests) => freeRequestsUsed,
      KeyRefused(:final source) => keyRefused(source: source.label),
      NoKey(:final source) => enterKeyForForecast(source: source.label),
      NoRainForecastHere() => noRainForecastHere,
      BadStatus() || SourceUnreachable() || UnreadableAnswer() => noForecast,
    };
  }
}

/// The local time of [time], as "14:05".
String clock(DateTime time) {
  final local = time.toLocal();
  return '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

/// [celsius] as "9°".
String degreesText(Celsius celsius) {
  return '${celsius.value.round()}°';
}

/// The time of the change of the headline, shown beside it.
DateTime? headlineTime(RainSummary summary) {
  return switch (summary) {
    ForecastEnded() => null,
    NoRain(:final until) || RainNow(stops: null, :final until) => until,
    RainNow(stops: final stops?) => stops,
    RainSoon(:final starts) => starts,
  };
}

/// Only the user can end [error]: a card asks for a permission or a key.
bool needsUser(Object error) {
  return switch (error) {
    LocationOff() || LocationRefused() || KeyRefused() || NoKey() => true,
    _ => false,
  };
}

/// At least 1, as for the minutes.
int _hours(Duration duration) {
  return math.max(1, (duration.inMinutes / 60).round());
}

/// At least 1, because the event is still to come.
int _minutes(Duration duration) {
  return math.max(1, (duration.inSeconds / 60).round());
}

String _twoDigits(int value) {
  return value.toString().padLeft(2, '0');
}
