import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/edge_fade.dart';

void main() {
  /// A row of [width] in a window of 200 × 20, with its scroll.
  Future<ScrollController> pumpRow(
    WidgetTester tester,
    double width,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            child: SizedBox(
              height: 20,
              width: 200,
              child: EdgeFade(
                child: SingleChildScrollView(
                  controller: scroll,
                  scrollDirection: Axis.horizontal,
                  child: ColoredBox(
                    color: Colors.black,
                    child: SizedBox(height: 20, width: width),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return scroll;
  }

  /// Whether the left and the right edges of the row fade.
  Future<List<bool>> fades(WidgetTester tester) async {
    final row = tester.renderObject<RenderRepaintBoundary>(
      find
          .descendant(
            matching: find.byType(RepaintBoundary),
            of: find.byType(Center),
          )
          .first,
    );
    final alphas = await tester.runAsync(() async {
      final image = await row.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      int alphaAt(int x) {
        return bytes?.getUint8((10 * 200 + x) * 4 + 3) ?? -1;
      }

      expect(alphaAt(100), 255);
      return [alphaAt(2), alphaAt(197)];
    });
    return [for (final alpha in alphas ?? const <int>[]) alpha < 60];
  }

  testWidgets(
    'a row that fits does not fade',
    (tester) async {
      await pumpRow(tester, 200);
      expect(await fades(tester), [false, false]);
    },
  );

  testWidgets(
    'a long row fades at each edge that hides a part of it',
    (
      tester,
    ) async {
      final scroll = await pumpRow(tester, 600);
      expect(await fades(tester), [false, true]);
      scroll.jumpTo(200);
      await tester.pumpAndSettle();
      expect(await fades(tester), [true, true]);
      scroll.jumpTo(400);
      await tester.pumpAndSettle();
      expect(await fades(tester), [true, false]);
    },
  );
}
