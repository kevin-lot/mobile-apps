import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/shared_run.dart';

void main() {
  late List<Completer<int>> works;

  Future<int> work() {
    return (works..add(Completer())).last.future;
  }

  setUp(() => works = []);

  test(
    'a call during the run joins it, a call after it starts another',
    () async {
      final shared = SharedRun<int>();
      expect(shared.running, isNull);
      final first = shared.run(work);
      expect(shared.run(work), same(first));
      expect(shared.running, same(first));
      works.single.complete(1);
      expect(await first, 1);
      expect(shared.running, isNull);

      final next = shared.run(work);
      works.last.complete(2);
      expect(await next, 2);
      expect(works, hasLength(2));
    },
  );

  test(
    'an error goes to each caller, and the next call starts again',
    () async {
      final shared = SharedRun<int>();
      final calls = [shared.run(work), shared.run(work)];
      final errors = [
        for (final call in calls) expectLater(call, throwsStateError),
      ];
      works.single.completeError(StateError('No'));
      await Future.wait(errors);
      expect(shared.running, isNull);
    },
  );

  test(
    'each key has its own run',
    () async {
      final shared = SharedRuns<String, int>();
      final a = shared.run('a', work);
      final b = shared.run('b', work);
      expect(shared.run('a', work), same(a));
      expect(works, hasLength(2));
      works.first.complete(1);
      expect(await a, 1);

      // The end of a run forgets its key only.
      expect(shared.run('b', work), same(b));
      final next = shared.run('a', work);
      expect(works, hasLength(3));
      works[1].complete(2);
      works[2].complete(3);
      expect(await Future.wait([b, next]), [2, 3]);
    },
  );

  test(
    'a key whose run failed starts again',
    () async {
      final shared = SharedRuns<String, int>();
      final failed = expectLater(shared.run('a', work), throwsStateError);
      works.single.completeError(StateError('No'));
      await failed;
      final next = shared.run('a', work);
      works.last.complete(1);
      expect(await next, 1);
    },
  );
}
