import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/artwork.dart';
import 'package:podkast/src/ui/progress_outline.dart';

import '../support/screen_alone.dart';

void main() {
  test(
    'the outline starts at 12 o\'clock and goes clockwise',
    () {
      const rect = Rect.fromLTWH(0, 0, 100, 100);
      final metric = outlinePath(rect, 10).computeMetrics().single;
      Offset at(double share) {
        return metric.getTangentForOffset(metric.length * share)?.position ?? fail('$share is not on the outline');
      }

      expect(at(0), const Offset(50, 0));
      expect(at(0.25).dx, moreOrLessEquals(100));
      expect(
        at(0.25).dy,
        moreOrLessEquals(50, epsilon: 0.5),
      );
      expect(
        at(0.5).dx,
        moreOrLessEquals(50, epsilon: 0.5),
      );
      expect(at(0.5).dy, moreOrLessEquals(100));
      expect(at(0.75).dx, moreOrLessEquals(0));
      expect(metric.isClosed, isTrue);
    },
  );

  testWidgets(
    'the artwork sits in the outline, with concentric corners',
    (
      tester,
    ) async {
      const size = 56.0;
      final inner = ProgressOutline.innerSide(size: size, strokeWidth: 2);
      await tester.pumpWidget(
        ProviderScope(
          child: screenAlone(
            Center(
              child: ProgressOutline(
                fraction: 0.3,
                size: size,
                child: Artwork(size: inner, url: null),
              ),
            ),
          ),
        ),
      );

      final outline = tester.getRect(find.byType(ProgressOutline));
      final artwork = tester.getRect(find.byType(Artwork));
      expect(outline.size, const Size.square(size));
      expect(artwork.center, outline.center);
      expect(
        artwork.width,
        size - 2 * (2 + ProgressOutline.gap),
      );
      final painter =
          tester
                  .widget<CustomPaint>(
                    find.descendant(
                      matching: find.byType(CustomPaint),
                      of: find.byType(ProgressOutline),
                    ),
                  )
                  .foregroundPainter
              as OutlinePainter;
      expect(painter.fraction, 0.3);
      expect(
        painter.radius,
        Artwork.radiusOf(inner) + ProgressOutline.gap + 2 / 2,
      );
    },
  );
}
