import 'package:flutter_test/flutter_test.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';

class _Hidden implements Failure {
  const _Hidden();

  @override
  String get message {
    return 'hidden';
  }
}

class _Lost implements Failure {
  const _Lost();

  @override
  String get message {
    return 'lost';
  }
}

void main() {
  const Result<int, _Lost> found = Ok(2);
  const Result<int, _Lost> lost = Err(_Lost());

  test(
    'a value goes through each step',
    () {
      expect(
        valueOf(found.map((value) => value * 2)),
        4,
      );
      expect(
        valueOf(found.andThen((value) => Ok('$value'))),
        '2',
      );
      expect(
        failureOf(found.andThen<int>((_) => const Err(_Lost()))),
        isA<_Lost>(),
      );
    },
  );

  test(
    'a failure becomes the one of another module',
    () {
      expect(
        failureOf(lost.mapFailure((_) => const _Hidden())),
        isA<_Hidden>(),
      );
      expect(
        valueOf(found.mapFailure((_) => const _Hidden())),
        2,
      );
    },
  );

  test(
    'a failure stops the steps',
    () {
      var calls = 0;
      final mapped = lost.map((value) {
        calls++;
        return value;
      });
      final chained = lost.andThen((value) {
        calls++;
        return Ok<int, _Lost>(value);
      });
      expect(failureOf(mapped), isA<_Lost>());
      expect(failureOf(chained), isA<_Lost>());
      expect(calls, 0);
    },
  );

  test(
    'a test that reads the other case fails',
    () {
      expect(() => valueOf(lost), throwsStateError);
      expect(() => failureOf(found), throwsStateError);
    },
  );
}
