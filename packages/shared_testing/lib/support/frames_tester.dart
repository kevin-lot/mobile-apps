/// The frames of a test, and a tap that first scrolls to its widget.
library;

import 'package:flutter_test/flutter_test.dart';

extension FramesTester on WidgetTester {
  /// Draws the frames of [time], one each [step]: an animation moves only with the frames.
  Future<void> pumpFor(
    Duration time, {
    Duration step = const Duration(milliseconds: 100),
  }) async {
    for (var passed = Duration.zero; passed < time; passed += step) {
      await pump(step);
    }
  }

  /// Scrolls until [finder] is on the screen, and taps it.
  Future<void> scrollAndTap(Finder finder) async {
    await ensureVisible(finder);
    await pump();
    await tap(finder);
  }

  /// Like [pumpAndSettle], for a screen with an animation that never ends. One second ends all the others.
  Future<void> settle() {
    return pumpFor(const Duration(seconds: 1));
  }
}
