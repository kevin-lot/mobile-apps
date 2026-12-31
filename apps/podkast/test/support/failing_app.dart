/// An app test that fails on purpose. `mise run local:check` runs it alone: the
/// run must end with the message of [fail], not hang (see `pumpApp`).
library;

import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

void main() {
  testWidgets(
    'fails on purpose, with the app open',
    (tester) async {
      await pumpApp(tester);
      await openDartWeekly(tester);
      fail('Reached the end, with the app open.');
    },
  );
}
