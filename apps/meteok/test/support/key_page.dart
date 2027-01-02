/// The page of the keys, as the user touches it.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/key_source.dart';
import 'package:meteok/src/ui/keys_screen.dart';
import 'package:shared_testing/support/frames_tester.dart';
import 'package:shared_ui/blinking_target.dart';

/// The page of the keys is open, and only the card of [source] blinks.
void expectTarget(KeySource source) {
  expect(find.byType(KeysScreen), findsOneWidget);
  final target = find.byType(BlinkingTarget);
  expect(target, findsOneWidget);
  expect(
    find.descendant(
      matching: find.text(source.label),
      of: target,
    ),
    findsOneWidget,
  );
}

/// The field of the key of [source], in the page of the keys.
Finder keyField(KeySource source) {
  return find.widgetWithText(TextField, '${source.label} key');
}

/// Saves the text of the field of [source].
Future<void> tapSave(
  WidgetTester tester,
  KeySource source,
) async {
  // Save turns on with the text.
  await tester.pump();
  // Rainbow is the first one.
  final save = source == .rainbow ? find.text('Save').first : find.text('Save').last;
  await tester.scrollAndTap(save);
  await tester.pumpAndSettle();
}
