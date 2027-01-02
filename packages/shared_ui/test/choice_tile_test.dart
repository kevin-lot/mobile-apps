import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/choice_tile.dart';

import 'support/screen_alone.dart';

void main() {
  /// The choices that the line gives.
  late List<int?> chosen;

  setUp(() => chosen = []);

  Future<void> open(
    WidgetTester tester, {
    required int? value,
  }) async {
    await tester.pumpWidget(
      screenAlone(
        Scaffold(
          body: ChoiceTile<int?>(
            choices: const [null, 1, 2],
            icon: Icons.table_rows_outlined,
            label: (choice) => choice == null ? 'Automatic' : 'Lines: $choice',
            onChosen: chosen.add,
            title: 'Lines',
            value: value,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Lines'));
    await tester.pumpAndSettle();
  }

  Finder radio(String label) {
    return find.widgetWithText(RadioListTile<int?>, label);
  }

  testWidgets(
    'the radio button of the value is on',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, value: 2);
      expect(
        tester.getSemantics(radio('Lines: 2')),
        isSemantics(isChecked: true),
      );
      expect(
        tester.getSemantics(radio('Lines: 1')),
        isSemantics(isChecked: false),
      );
      semantics.dispose();
    },
  );

  testWidgets(
    'a tap on a choice gives it and closes the list',
    (tester) async {
      await open(tester, value: 2);
      await tester.tap(radio('Lines: 1'));
      await tester.pumpAndSettle();
      expect(chosen, [1]);
      expect(find.byType(SimpleDialog), findsNothing);
    },
  );

  testWidgets(
    'null is a choice too',
    (tester) async {
      await open(tester, value: 2);
      await tester.tap(radio('Automatic'));
      await tester.pumpAndSettle();
      expect(chosen, [null]);
    },
  );
}
