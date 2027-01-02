import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_testing/support/real_time_tester.dart';

void main() {
  const limit = Duration(milliseconds: 50);

  Matcher failsWith(String message) {
    return throwsA(
      isA<TestFailure>().having(
        (failure) => failure.message,
        'message',
        message,
      ),
    );
  }

  testWidgets(
    'a condition that is true already: no frame',
    (tester) async {
      final frames = tester.binding.transientCallbackCount;
      var asked = 0;
      await tester.waitUntil(
        'nothing',
        () {
          asked++;
          return asked == 1;
        },
      );
      expect(asked, 1);
      expect(
        tester.binding.transientCallbackCount,
        frames,
      );
    },
  );

  testWidgets(
    'it lets the real time pass, with frames',
    (tester) async {
      final text = ValueNotifier('before');
      addTearDown(text.dispose);
      await tester.pumpWidget(
        ValueListenableBuilder(
          builder: (_, value, _) => Text(value, textDirection: .ltr),
          valueListenable: text,
        ),
      );
      await tester.runAsync(() async {
        Timer(
          const Duration(milliseconds: 30),
          () => text.value = 'after',
        );
      });
      await tester.waitFor(find.text('after'));
      expect(find.text('after'), findsOneWidget);
    },
  );

  testWidgets(
    'the animations move during the wait',
    (tester) async {
      final animation = AnimationController(
        duration: const Duration(milliseconds: 50),
        vsync: tester,
      );
      addTearDown(animation.dispose);
      unawaited(animation.forward());
      await tester.waitUntil(
        'the animation ends',
        () => animation.isCompleted,
      );
      expect(animation.isCompleted, isTrue);
    },
  );

  testWidgets(
    'a condition can wait too',
    (tester) async {
      var asked = 0;
      await tester.waitUntil(
        'the third time',
        () async {
          asked++;
          return asked == 3;
        },
      );
      expect(asked, 3);
    },
  );

  testWidgets(
    'at the limit, it fails and tells what did not come',
    (
      tester,
    ) async {
      await expectLater(
        tester.waitUntil('the file', () => false, limit: limit),
        failsWith('Waited 50 ms in real time for: the file'),
      );
      await expectLater(
        tester.waitFor(find.text('Saved'), limit: limit),
        failsWith('Waited 50 ms in real time for: widget with text "Saved"'),
      );
    },
  );
}
