import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/library/freshness.dart';

void main() {
  final now = DateTime(2026, 12, 14, 20);
  bool stale(Duration age) {
    return isStale(
      now.subtract(age),
      const Duration(seconds: 10),
      now: now,
    );
  }

  test(
    'read again: never read, or as old as the limit',
    () {
      expect(
        isStale(
          null,
          const Duration(seconds: 10),
          now: now,
        ),
        isTrue,
      );
      expect(
        stale(const Duration(seconds: 9)),
        isFalse,
      );
      expect(
        stale(const Duration(seconds: 10)),
        isTrue,
      );
    },
  );

  test(
    'a date in the future, after a change of the clock: read again',
    () {
      expect(
        stale(const Duration(minutes: -1)),
        isTrue,
      );
    },
  );
}
