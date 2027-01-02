import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/list_divider.dart';
import 'package:shared_ui/ordered_list.dart';

import 'support/screen_alone.dart';

void main() {
  late List<String> items;

  Future<void> open(WidgetTester tester) {
    return tester.pumpWidget(
      screenAlone(
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => OrderedList(
              header: TextButton(
                onPressed: () => setState(() => items = [...items, 'New']),
                child: const Text('Add'),
              ),
              items: items,
              keyOf: ValueKey.new,
              onMove: (from, to) => setState(() {
                final moved = [...items];
                moved.insert(to, moved.removeAt(from));
                items = moved;
              }),
              onRemove: (item) async => setState(() => items = [...items.where((other) => other != item)]),
              removeLabel: 'Remove',
              rowBuilder: (item, index) => ListTile(title: Text(item)),
            ),
          ),
        ),
      ),
    );
  }

  setUp(() => items = ['A', 'B', 'C']);

  testWidgets(
    'a long press moves a row',
    (tester) async {
      final vibrations = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') vibrations.add(call.arguments);
          return null;
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await open(tester);
      final gesture = await tester.startGesture(tester.getCenter(find.text('A')));
      expect(find.byType(LiftedRow), findsNothing);
      await tester.pump(kLongPressTimeout + kPressTimeout);
      // Before any move: the user feels and sees that the row is held.
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        vibrations,
        ['HapticFeedbackType.mediumImpact'],
      );
      expect(
        tester.widget<LiftedRow>(find.byType(LiftedRow)).lift,
        1,
      );
      for (var step = 0; step < 4; step++) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(items, ['B', 'A', 'C']);
      expect(find.byType(LiftedRow), findsNothing);
    },
  );

  testWidgets(
    'a swipe removes its row',
    (tester) async {
      await open(tester);
      expect(
        find.byType(ListDivider),
        findsNWidgets(2),
      );
      await tester.drag(find.text('B'), const Offset(-700, 0));
      await tester.pumpAndSettle();
      expect(items, ['A', 'C']);
      expect(find.byType(ListDivider), findsOneWidget);
    },
  );

  testWidgets(
    'the first rows are there; an added one unfolds',
    (tester) async {
      double unfoldedOf(String item) {
        return tester
            .widget<SizeTransition>(
              find
                  .ancestor(
                    matching: find.byType(SizeTransition),
                    of: find.text(item),
                  )
                  .first,
            )
            .sizeFactor
            .value;
      }

      await open(tester);
      expect(unfoldedOf('A'), 1);

      await tester.tap(find.text('Add'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        unfoldedOf('New'),
        inExclusiveRange(0, 1),
      );
      await tester.pumpAndSettle();
      expect(unfoldedOf('New'), 1);
    },
  );
}
