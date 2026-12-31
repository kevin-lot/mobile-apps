import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/rain/graph_hours.dart';
import 'package:meteok/src/rain/hourly_forecast.dart';
import 'package:meteok/src/ui/rain_parts.dart';
import 'package:meteok/src/ui/temperature_colors.dart';
import 'package:meteok/src/ui/temperature_view.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:shared_testing/image_bytes.dart';
import 'package:shared_testing/real_time.dart';

void main() {
  testWidgets(
    'the line has the colors of the map: warmer, more orange',
    (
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
          localizationsDelegates: meteokTextsDelegates,
        ),
      );
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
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

      void near({
        required Color color,
        required Color expected,
      }) {
        expect(color.r, closeTo(expected.r, 0.03));
        expect(color.g, closeTo(expected.g, 0.03));
        expect(color.b, closeTo(expected.b, 0.03));
      }

      // The point of 15° is in the middle of the graph, on its dot.
      near(
        color: at(
          const Offset(
            100,
            RainGraph.barHeight / 2,
          ),
        ),
        expected: temperatureColor(const Celsius(15)),
      );
      // Higher on the line, at 22.5°: the color of these degrees.
      final labels = 12 * 1.6;
      final y = RainGraph.barHeight / 2 - (RainGraph.barHeight - 2 * labels) / 4;
      near(
        color: at(Offset(150, y)),
        expected: temperatureColor(const Celsius(22.5)),
      );
    },
  );

  testWidgets(
    'each time is under its point, also with a point missing',
    (
      tester,
    ) async {
      final start = DateTime.utc(2026, 12, 19, 12);
      DateTime quarter(int i) {
        return start.add(Duration(minutes: 15 * i));
      }

      final day = RainPeriod.plus24.hours(start);
      final quarters = [quarter(0), quarter(2), quarter(3), quarter(4)];
      for (final hours in [
        day,
        GraphHours(
          end: quarters.last,
          start: start,
          times: quarters,
        ),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: SizedBox(
                width: 380,
                child: TemperatureGraph(
                  hours: hours,
                  steps: [
                    for (final time in hours.times) Temperature(time: time, value: const Celsius(8)),
                  ],
                ),
              ),
            ),
            localizationsDelegates: meteokTextsDelegates,
          ),
        );
        final graph = tester.getRect(find.byType(TemperatureGraph));
        Rect text(int i) {
          return tester.getRect(find.byType(Text).at(i));
        }

        final last = hours.times.length - 1;
        expect(
          text(0).left,
          moreOrLessEquals(graph.left),
        );
        expect(
          text(last).right,
          moreOrLessEquals(graph.right),
        );
        for (var i = 1; i < last; i++) {
          expect(
            text(i).center.dx,
            moreOrLessEquals(
              graph.left + graph.width * hours.placeOf(hours.times[i]),
              epsilon: 1,
            ),
            reason: '${hours.times[i]}',
          );
        }
      }
    },
  );
}
