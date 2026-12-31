import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/messages.dart';

void main() {
  testWidgets(
    'a message waits for its turn, or takes it',
    (tester) async {
      final key = GlobalKey<ScaffoldMessengerState>();
      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(),
          scaffoldMessengerKey: key,
        ),
      );
      key.currentState
        ?..say('one')
        ..say('two');
      await tester.pumpAndSettle();
      expect(find.text('one'), findsOneWidget);
      expect(find.text('two'), findsNothing);

      key.currentState?.clearSnackBars();
      await tester.pumpAndSettle();
      key.currentState?.say('three');
      await tester.pumpAndSettle();
      key.currentState?.sayNow('four');
      await tester.pumpAndSettle();
      expect(find.text('three'), findsNothing);
      expect(find.text('four'), findsOneWidget);
    },
  );

  testWidgets(
    'a message with an undo ends with the tap, or alone',
    (
      tester,
    ) async {
      final key = GlobalKey<ScaffoldMessengerState>();
      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(),
          scaffoldMessengerKey: key,
        ),
      );
      final undone = <bool>[];
      Future<void> show() async {
        key.currentState?.sayWithUndo('Deleted', undo: 'Undo').then(undone.add).ignore();
        await tester.pumpAndSettle();
        expect(undone, isEmpty);
      }

      await show();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undone, [true]);

      undone.clear();
      await show();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.text('Deleted'), findsNothing);
      expect(undone, [false]);

      // Another message during the exit of this one: the tap still counts.
      undone.clear();
      await show();
      await tester.tap(find.text('Undo'));
      await tester.pump(const Duration(milliseconds: 50));
      key.currentState?.sayNow('Other');
      await tester.pumpAndSettle();
      expect(find.text('Other'), findsOneWidget);
      expect(undone, [true]);
    },
  );
}
