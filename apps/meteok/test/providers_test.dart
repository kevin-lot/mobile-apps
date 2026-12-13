import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/rain/rain_forecast.dart';

void main() {
  test('the minutes do not wait for the hours', () async {
    var started = false;
    final container = ProviderContainer.test(
      overrides: [
        hoursProvider.overrideWith((_) => Completer<HourlyForecast>().future),
        rainProvider.overrideWith((_) {
          started = true;
          return Completer<RainForecast>().future;
        }),
      ],
    );
    container.listen(hourlyProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    expect(started, isTrue);
  });
}
