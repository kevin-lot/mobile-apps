/// The words of the views: the headlines, the lines under them, the problems.
library;

import 'package:shared_http/status_code.dart';

import '../place.dart';
import '../rain/hourly_forecast.dart';
import '../rain/rain_forecast.dart';
import '../rain/source_failure.dart';

const _noForecast =
    "Can't get the forecast. Check the connection, then try again.";

/// The local time of [time], as "14:05".
String clock(DateTime time) {
  final local = time.toLocal();
  return '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

/// The local day and time of [time], as "Sun 10:00".
String dayClock(DateTime time) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${days[time.toLocal().weekday - 1]} ${clock(time)}';
}

/// The sentence of a day that the user reads first: when the rain starts.
String dayHeadline(DayForecast day, RainPeriod period, DateTime now) {
  if (day.steps.isEmpty) return 'No forecast yet';
  final rain = day.steps.where((step) => step.level.isWet).firstOrNull;
  if (rain != null) {
    return rain.start.isAfter(now)
        ? 'Rain in ${_hours(rain.start.difference(now))}'
        : 'Rain this hour';
  }
  // An hour that is not known is not a dry hour.
  if (!day.complete) return 'Some hours are missing';
  return switch (period) {
    // Not always 24: the period starts at the hour of now.
    RainPeriod.plus24 => 'No rain for ${_hours(day.end.difference(now))}',
    // With no time: the first 24 hours can have rain.
    RainPeriod.plus48 => 'No rain',
  };
}

/// [celsius] as "9°".
String degrees(Celsius celsius) => '${celsius.value.round()}°';

/// The sentence that the user reads first: when the rain starts or stops.
/// [headlineTime] gives the time of this change.
String headline(RainSummary summary, DateTime now) => switch (summary) {
  ForecastEnded() => 'Updating',
  NoRain(:final until) => 'No rain for ${_minutes(until.difference(now))}',
  RainNow(stops: final stops?) =>
    'Rain stops in ${_minutes(stops.difference(now))}',
  RainNow(:final until) => 'Rain for ${_minutes(until.difference(now))}',
  RainSoon(:final starts) => 'Rain in ${_minutes(starts.difference(now))}',
};

/// The time of the change of the headline, shown beside it.
DateTime? headlineTime(RainSummary summary) => switch (summary) {
  ForecastEnded() => null,
  NoRain(:final until) || RainNow(stops: null, :final until) => until,
  RainNow(stops: final stops?) => stops,
  RainSoon(:final starts) => starts,
};

/// [headlineTime] for a screen reader: a time to the end, or the time of a
/// change.
String headlineTimeWords(RainSummary summary, DateTime time) =>
    switch (summary) {
      NoRain() || RainNow(stops: null) => 'until ${clock(time)}',
      _ => 'at ${clock(time)}',
    };

/// [level] for a screen reader.
String levelName(RainLevel level) => switch (level) {
  RainLevel.dry => 'dry',
  RainLevel.heavy => 'heavy rain',
  RainLevel.light => 'light rain',
  RainLevel.moderate => 'moderate rain',
};

/// Only the user can end [error]: a card asks for a permission or a key.
bool needsUser(Object error) => switch (error) {
  LocationOff() ||
  LocationRefused() ||
  NoRainbowKey() ||
  BadStatus(
    statusCode: StatusCode.unauthorized || StatusCode.forbidden,
  ) => true,
  _ => false,
};

/// The problem of [error] for the user: what happened, then what to do.
String problem(Object error) => switch (error) {
  final LocationFailure failure => _locationProblem(failure),
  final SourceFailure failure => _sourceProblem(failure),
  _ => _noForecast,
};

/// The temperatures of a period for a screen reader.
String rangeWords(TemperatureRange range) =>
    'from ${range.lowest.value.round()} to ${range.highest.value.round()} degrees';

/// [rate] in mm/h, with no unit: one decimal under 1.
String rateText(RainRate rate) =>
    rate.value < 1 ? rate.value.toStringAsFixed(1) : '${rate.value.round()}';

/// The rain of [steps] for a screen reader: one part for each change.
String timelineWords(List<RainStep> steps) {
  final parts = <String>[];
  for (final (i, step) in steps.indexed) {
    final next = i + 1 == steps.length ? null : steps[i + 1];
    final gap = next != null && next.start.isAfter(step.end);
    if (!gap && next?.level == step.level) continue;
    parts.add('${levelName(step.level)} until ${clock(step.end)}');
    if (gap) parts.add('not known until ${clock(next.start)}');
  }
  return 'From ${clock(steps.first.start)}: ${parts.join(', ')}';
}

/// "5 h": at least 1, as for the minutes.
String _hours(Duration duration) {
  final hours = (duration.inMinutes / 60).round();
  return '${hours < 1 ? 1 : hours} h';
}

String _locationProblem(LocationFailure failure) => switch (failure) {
  LocationOff() => 'The location of the phone is off. Turn it on.',
  LocationRefused() =>
    'Meteok needs your location to show the weather where you are.',
  NoPosition() => "Can't find where you are. Go near a window, then try again.",
};

/// "10 min": at least 1, because the event is still to come.
String _minutes(Duration duration) {
  final minutes = (duration.inSeconds / 60).round();
  return '${minutes < 1 ? 1 : minutes} min';
}

String _sourceProblem(SourceFailure failure) => switch (failure) {
  BadStatus(statusCode: StatusCode.unauthorized || StatusCode.forbidden) =>
    'Rainbow refused the API key.',
  BadStatus(statusCode: StatusCode.tooManyRequests) =>
    'The free requests are used for now. Try again later.',
  NoRainbowKey() => 'Enter the Rainbow API key to see the forecast.',
  NoRainForecastHere() => 'Rainbow has no rain forecast here.',
  BadStatus() ||
  NoPortalKey() ||
  SourceUnreachable() ||
  UnreadableAnswer() => _noForecast,
};

String _twoDigits(int value) => value.toString().padLeft(2, '0');
