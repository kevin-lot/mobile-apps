import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/color_scale.dart';
import 'package:meteok/src/ui/texts.dart';

void main() {
  const stops = <ColorStop>[
    ColorStop(color: Color(0xFF000000), value: 0),
    ColorStop(color: Color(0xFFFFFFFF), value: 10),
  ];

  test(
    'each stop has its color, the ends stay, a mix between',
    () {
      expect(colorAt(stops, 0), stops.first.color);
      expect(colorAt(stops, 10), stops.last.color);
      expect(colorAt(stops, -5), stops.first.color);
      expect(colorAt(stops, 50), stops.last.color);
      expect(
        colorAt(stops, 5),
        Color.lerp(stops.first.color, stops.last.color, 0.5),
      );
    },
  );

  testWidgets(
    'a legend narrower than its labels does not fail',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(
            child: SizedBox(
              width: 10,
              child: ColorScale(
                colors: [Color(0xFF000000), Color(0xFFFFFFFF)],
                labels: ['a long label', 'another long label'],
              ),
            ),
          ),
          localizationsDelegates: meteokTextsDelegates,
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the labels go from the left edge to the right one',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Center(
            child: SizedBox(
              width: 300,
              child: ColorScale(
                colors: [Color(0xFF000000), Color(0xFFFFFFFF)],
                labels: ['low', 'middle', 'high'],
              ),
            ),
          ),
          localizationsDelegates: meteokTextsDelegates,
        ),
      );
      final scale = tester.getRect(find.byType(ColorScale));
      expect(
        tester.getTopLeft(find.text('low')).dx,
        scale.left,
      );
      expect(
        tester.getTopRight(find.text('high')).dx,
        scale.right,
      );
      expect(
        tester.getCenter(find.text('middle')).dx,
        closeTo(scale.center.dx, 1),
      );
    },
  );
}
