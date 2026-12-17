import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/ui/temperature_colors.dart';

void main() {
  test('each stop has its color, and the ends stay', () {
    for (final (degrees, color) in temperatureStops) {
      expect(temperatureColor(degrees), color);
    }
    expect(temperatureColor(-30), temperatureStops.first.$2);
    expect(temperatureColor(50), temperatureStops.last.$2);
  });

  test('between two stops, a mix of their colors', () {
    final mixed = temperatureColor(15);
    expect(mixed, isNot(temperatureColor(10)));
    expect(mixed, isNot(temperatureColor(20)));
  });
}
