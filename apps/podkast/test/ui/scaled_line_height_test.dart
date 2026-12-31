import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/player/player_screen.dart';

/// 14 sp and less doubles; larger sizes grow by half.
class _Nonlinear extends TextScaler {
  const _Nonlinear();

  @override
  double get textScaleFactor {
    return 2;
  }

  @override
  TextScaler clamp({
    double maxScaleFactor = 1,
    double minScaleFactor = 0,
  }) {
    return this;
  }

  @override
  double scale(double fontSize) {
    return fontSize <= 14 ? fontSize * 2 : fontSize * 1.5;
  }
}

void main() {
  const label = TextStyle(fontSize: 14, height: 20 / 14);

  test(
    'one line grows with the font size',
    () {
      expect(
        scaledLineHeight(TextScaler.noScaling, label),
        moreOrLessEquals(20),
      );
      expect(
        scaledLineHeight(const TextScaler.linear(2), label),
        moreOrLessEquals(40),
      );
    },
  );

  test(
    'from the font size: a small font can grow more than a large one',
    () {
      // As Android 14: 14 sp doubles, larger sizes grow less.
      final height = scaledLineHeight(const _Nonlinear(), label);
      expect(height, moreOrLessEquals(28 * 20 / 14));
      expect(
        height,
        greaterThan(const _Nonlinear().scale(20)),
      );
    },
  );
}
