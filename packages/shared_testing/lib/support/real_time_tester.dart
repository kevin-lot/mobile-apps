/// Waits in real time. In a widget test the time is simulated, but a file is
/// read and an image is decoded in real time.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Long, so that a busy computer does not make a test fail.
const _limit = Duration(seconds: 10);

const _step = Duration(milliseconds: 10);

extension RealTimeTester on WidgetTester {
  /// The value of [work], that needs real time.
  Future<T> inRealTime<T extends Object>(Future<T> Function() work) async {
    return await runAsync(work) ?? fail('The work in real time has failed');
  }

  /// Waits until [finder] finds a widget.
  Future<void> waitFor(
    Finder finder, {
    Duration limit = _limit,
  }) {
    return waitUntil(
      finder.describeMatch(Plurality.one),
      () => finder.evaluate().isNotEmpty,
      limit: limit,
    );
  }

  /// Pumps frames until [done]. At the [limit], the test fails and tells
  /// [what] did not come.
  Future<void> waitUntil(
    String what,
    FutureOr<bool> Function() done, {
    Duration limit = _limit,
  }) async {
    final watch = Stopwatch()..start();
    while (!await done()) {
      if (watch.elapsed >= limit) {
        fail('Waited ${limit.inMilliseconds} ms in real time for: $what');
      }
      await runAsync(() => Future<void>.delayed(_step));
      // The simulated time passes too: an animation can come before the file.
      await pump(_step);
    }
  }
}
