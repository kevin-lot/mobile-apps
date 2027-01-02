import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/rain/rain_forecast.dart';
import 'package:meteok/src/rain/source_failure.dart';
import 'package:meteok/src/ui/rain_words.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:shared_http/status_code.dart';

import '../support/forecasts.dart';

void main() {
  final texts = lookupMeteokTexts(const Locale('en'));
  // The app gets the names of the days with the texts of Material.
  setUpAll(initializeDateFormatting);

  final now = firstStep.add(const Duration(minutes: 2));

  test(
    'rain soon: in how many minutes',
    () {
      final summary = RainSoon(
        level: RainLevel.moderate,
        starts: stepStart(2),
        stops: stepStart(6),
      );
      expect(
        texts.headline(summary, now),
        'Rain in 8 min',
      );
    },
  );

  test(
    'rain now: when it stops',
    () {
      final summary = RainNow(
        level: RainLevel.heavy,
        stops: stepStart(3),
        until: stepStart(9),
      );
      expect(
        texts.headline(summary, now),
        'Rain stops in 13 min',
      );
    },
  );

  test(
    'rain now to the end of the forecast: until its end, not "an hour"',
    () {
      final summary = RainNow(
        level: RainLevel.light,
        until: stepStart(9),
      );
      expect(
        texts.headline(summary, now),
        'Rain for 58 min',
      );
      expect(headlineTime(summary), stepStart(9));
      expect(
        texts.headlineTimeWords(summary, stepStart(9)),
        'until ${clock(stepStart(9))}',
      );
    },
  );

  test(
    'no rain: for how long, and the time beside',
    () {
      final summary = NoRain(until: stepStart(9));
      expect(
        texts.headline(summary, now),
        'No rain for 58 min',
      );
      expect(headlineTime(summary), stepStart(9));
      expect(
        texts.headlineTimeWords(summary, stepStart(9)),
        'until ${clock(stepStart(9))}',
      );
    },
  );

  test(
    'the time beside the headline: when the rain starts or stops',
    () {
      final soon = RainSoon(
        level: RainLevel.light,
        starts: stepStart(2),
      );
      expect(headlineTime(soon), stepStart(2));
      expect(
        texts.headlineTimeWords(soon, stepStart(2)),
        'at ${clock(stepStart(2))}',
      );
      final stopping = RainNow(
        level: RainLevel.heavy,
        stops: stepStart(3),
        until: stepStart(9),
      );
      expect(headlineTime(stopping), stepStart(3));
      expect(
        headlineTime(const ForecastEnded()),
        isNull,
      );
    },
  );

  test(
    'less than one minute to wait: 1 min, never 0',
    () {
      final summary = RainSoon(level: RainLevel.light, starts: now);
      expect(
        texts.headline(summary, now),
        'Rain in 1 min',
      );
    },
  );

  test(
    'the clock has two digits for the hours and the minutes',
    () {
      expect(
        clock(DateTime(2026, 1, 1, 7, 5)),
        '07:05',
      );
    },
  );

  test(
    'the day before the time, in the time zone of the phone',
    () {
      expect(
        texts.dayClock(DateTime(2026, 12, 13, 10)),
        'Sun 10:00',
      );
      expect(
        texts.dayClock(DateTime(2026, 12, 14, 10)),
        'Mon 10:00',
      );
      final time = DateTime(2026, 12, 14, 0, 30);
      expect(
        texts.dayClock(time.toUtc()),
        'Mon 00:30',
      );
    },
  );

  test(
    'the days and the numbers follow the language',
    () {
      final french = lookupMeteokTexts(const Locale('fr'));
      expect(
        french.dayClock(DateTime(2026, 12, 13, 10)),
        'dim. 10:00',
      );
      expect(
        french.rateText(const RainRate(0.64)),
        '0,6',
      );
    },
  );

  test(
    'a screen reader hears each change of the rain',
    () {
      final steps = forecast([
        RainLevel.dry,
        RainLevel.dry,
        RainLevel.light,
        RainLevel.light,
        RainLevel.dry,
        RainLevel.dry,
        RainLevel.dry,
        RainLevel.dry,
        RainLevel.dry,
      ]).steps;
      expect(
        texts.timelineWords(steps),
        'From ${clock(stepStart(0))}: dry until ${clock(stepStart(2))}, '
        'light rain until ${clock(stepStart(4))}, '
        'dry until ${clock(stepStart(9))}',
      );
    },
  );

  test(
    'a screen reader hears the hours that are not known',
    () {
      final steps = forecast(List.filled(4, RainLevel.dry)).steps..removeAt(2);
      expect(
        texts.timelineWords(steps),
        'From ${clock(stepStart(0))}: dry until ${clock(stepStart(2))}, '
        'not known until ${clock(stepStart(3))}, '
        'dry until ${clock(stepStart(4))}',
      );
    },
  );

  test(
    'each problem tells the user what to do',
    () {
      expect(
        texts.problem(const LocationOff()),
        contains('Turn it on'),
      );
      expect(
        texts.problem(const LocationRefused(forever: true)),
        contains('location'),
      );
      expect(
        texts.problem(const NoRainForecastHere()),
        contains('no rain forecast here'),
      );
      expect(
        texts.problem(BadStatus(StatusCode(500))),
        contains('try again'),
      );
      expect(
        texts.problem(const SourceUnreachable('closed')),
        contains('connection'),
      );
      expect(
        texts.problem(const NoPosition()),
        contains("Can't find where you are"),
      );
    },
  );

  test(
    'no key, or no free request left: their own words',
    () {
      expect(
        texts.problem(const NoKey(.rainbow)),
        contains('Enter the Rainbow'),
      );
      expect(
        texts.problem(
          const BadStatus(
            StatusCode.tooManyRequests,
          ),
        ),
        contains('free requests'),
      );
    },
  );

  test(
    'a refused key is not a problem of connection',
    () {
      expect(
        texts.problem(const KeyRefused(.rainbow)),
        'Rainbow refused the API key.',
      );
    },
  );

  test(
    'a rate of rain: one decimal under 1 mm/h, or a whole number',
    () {
      expect(
        texts.rateText(const RainRate(0.115)),
        '0.1',
      );
      expect(
        texts.rateText(const RainRate(0.64)),
        '0.6',
      );
      expect(
        texts.rateText(const RainRate(2.05)),
        '2',
      );
      expect(
        texts.rateText(const RainRate(20.5)),
        '21',
      );
    },
  );
}
