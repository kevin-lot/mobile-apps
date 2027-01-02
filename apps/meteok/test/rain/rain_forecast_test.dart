import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/rain/rain_forecast.dart';

import '../support/forecasts.dart';

const _dry = RainLevel.dry;
const _heavy = RainLevel.heavy;
const _light = RainLevel.light;
const _moderate = RainLevel.moderate;

void main() {
  final now = firstStep.add(const Duration(minutes: 2));

  test(
    'dry for all the hour: no rain until the end',
    () {
      final summary = forecast(List.filled(9, _dry)).summary(now);
      expect(
        summary,
        isA<NoRain>().having((s) => s.until, 'until', stepStart(9)),
      );
    },
  );

  test(
    'rain later: when it starts, its strongest level, when it stops',
    () {
      final summary = forecast([
        _dry, _dry, _light, _heavy, _moderate, _dry, _dry, _dry, _dry, //
      ]).summary(now);
      expect(
        summary,
        isA<RainSoon>()
            .having((s) => s.starts, 'starts', stepStart(2))
            .having((s) => s.level, 'level', _heavy)
            .having((s) => s.stops, 'stops', stepStart(5)),
      );
    },
  );

  test(
    'rain later until the end: no time when it stops',
    () {
      final summary = forecast([
        _dry, _dry, _dry, _dry, _dry, _dry, _dry, _light, _light, //
      ]).summary(now);
      expect(
        summary,
        isA<RainSoon>().having((s) => s.stops, 'stops', isNull),
      );
    },
  );

  test(
    'rain now: when it stops',
    () {
      final summary = forecast([
        _moderate, _light, _dry, _dry, _dry, _dry, _heavy, _dry, _dry, //
      ]).summary(now);
      expect(
        summary,
        isA<RainNow>().having((s) => s.level, 'level', _moderate).having((s) => s.stops, 'stops', stepStart(2)),
      );
    },
  );

  test(
    'rain now for all the hour: no time when it stops',
    () {
      final summary = forecast(List.filled(9, _light)).summary(now);
      expect(
        summary,
        isA<RainNow>().having((s) => s.stops, 'stops', isNull).having((s) => s.until, 'until', stepStart(9)),
      );
    },
  );

  test(
    'a step that ended is ignored: the rain stopped',
    () {
      final later = stepStart(1).add(const Duration(minutes: 1));
      final summary = forecast([_heavy, ...List.filled(8, _dry)]).summary(later);
      expect(summary, isA<NoRain>());
    },
  );

  test(
    'the first step is still to come: the rain is soon, not now',
    () {
      final before = firstStep.subtract(const Duration(minutes: 3));
      final summary = forecast(List.filled(9, _light)).summary(before);
      expect(
        summary,
        isA<RainSoon>().having((s) => s.starts, 'starts', firstStep),
      );
    },
  );

  test(
    'all the steps ended: the forecast must be updated',
    () {
      final summary = forecast(List.filled(9, _light)).summary(stepStart(9));
      expect(summary, isA<ForecastEnded>());
    },
  );
}
