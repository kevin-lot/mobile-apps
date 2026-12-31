import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/ui/color_scale.dart';
import 'package:meteok/src/ui/temperature_colors.dart';

void main() {
  test(
    'each stop has its color, and the ends stay',
    () {
      for (final ColorStop(:color, :value) in temperatureStops) {
        expect(temperatureColor(Celsius(value)), color);
      }
      expect(
        temperatureColor(const Celsius(-30)),
        temperatureStops.first.color,
      );
      expect(
        temperatureColor(const Celsius(50)),
        temperatureStops.last.color,
      );
    },
  );

  test(
    'between two stops, a mix of their colors',
    () {
      final mixed = temperatureColor(const Celsius(15));
      expect(
        mixed,
        isNot(temperatureColor(const Celsius(10))),
      );
      expect(
        mixed,
        isNot(temperatureColor(const Celsius(20))),
      );
    },
  );
}
