/// The page of the Podcast Index key, as the user touches it.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_testing/support/frames_tester.dart';

/// Removes the key of the page, and answers yes to the question.
Future<void> tapRemove(WidgetTester tester) async {
  await tester.scrollAndTap(find.text('Remove'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
  await tester.pumpAndSettle();
}

/// Saves the key and the secret of the page.
Future<void> tapSave(WidgetTester tester) async {
  // Save turns on with the texts.
  await tester.pump();
  await tester.scrollAndTap(find.text('Save'));
  await tester.pumpAndSettle();
}
