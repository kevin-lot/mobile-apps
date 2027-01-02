/// The phone that a test runs on: see [TestPhone].
library;

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// The phone of the test that runs.
const phone = TestPhone();

/// The size and the settings of the phone. Each one goes back to its first value at the end of the test.
class TestPhone {
  const TestPhone();

  /// As with "Remove animations" in the settings of Android: Flutter reads it too, and shortens its own animations.
  set animations(bool on) {
    _dispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: !on);
    addTearDown(_dispatcher.clearAccessibilityFeaturesTestValue);
  }

  /// The size of the screen, in logical pixels.
  set size(Size size) {
    final view = _dispatcher.implicitView ?? fail('A test has one view');
    view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(view.reset);
  }

  /// How many times larger the letters are.
  set textScale(double scale) {
    _dispatcher.textScaleFactorTestValue = scale;
    addTearDown(_dispatcher.clearTextScaleFactorTestValue);
  }

  TestPlatformDispatcher get _dispatcher {
    return TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
  }
}
