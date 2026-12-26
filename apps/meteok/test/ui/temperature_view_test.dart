import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/rain/graph_hours.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/ui/rain_parts.dart';
import 'package:meteok/src/ui/temperature_colors.dart';
import 'package:meteok/src/ui/temperature_view.dart';
import 'package:shared_testing/image_bytes.dart';
import 'package:shared_testing/real_time.dart';

void main() {
  testWidgets('the line has the colors of the map: warmer, more orange', (
    tester,
  ) async {
    final start = DateTime.utc(2026, 12, 19, 12);
    final end = start.add(const Duration(hours: 2));
    const key = ValueKey('graph');
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox(
              width: 200,
              child: TemperatureGraph(
                hours: GraphHours(end: end, start: start, times: const []),
                steps: [
                  Temperature(time: start, value: const Celsius(0)),
                  Temperature(
                    time: start.add(const Duration(hours: 1)),
                    value: const Celsius(15),
                  ),
                  Temperature(time: end, value: const Celsius(30)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(key),
    );
    final pixels = await tester.inRealTime(() async {
      final image = await boundary.toImage();
      final bytes = await image.readBytes(format: .rawStraightRgba);
      image.dispose();
      return bytes;
    });
    Color at(Offset point) {
      final i = (point.dy.round() * 200 + point.dx.round()) * 4;
      return Color.fromARGB(
        pixels.getUint8(i + 3),
        pixels.getUint8(i),
        pixels.getUint8(i + 1),
        pixels.getUint8(i + 2),
      );
    }

    void near(Color color, Color expected) {
      expect(color.r, closeTo(expected.r, 0.03));
      expect(color.g, closeTo(expected.g, 0.03));
      expect(color.b, closeTo(expected.b, 0.03));
    }

    // The point of 15° is in the middle of the graph, on its dot.
    near(
      at(const Offset(100, RainGraph.barHeight / 2)),
      temperatureColor(const Celsius(15)),
    );
    // Higher on the line, at 22.5°: the color of these degrees.
    final labels = 12 * 1.6;
    final y = RainGraph.barHeight / 2 - (RainGraph.barHeight - 2 * labels) / 4;
    near(at(Offset(150, y)), temperatureColor(const Celsius(22.5)));
  });
}
