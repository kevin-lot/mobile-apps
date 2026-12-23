import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/messages.dart';

void main() {
  testWidgets('a message waits for its turn, or takes it', (tester) async {
    final key = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      MaterialApp(home: const Scaffold(), scaffoldMessengerKey: key),
    );
    key.currentState!
      ..say('one')
      ..say('two');
    await tester.pumpAndSettle();
    expect(find.text('one'), findsOneWidget);
    expect(find.text('two'), findsNothing);

    key.currentState!.clearSnackBars();
    await tester.pumpAndSettle();
    key.currentState!.say('three');
    await tester.pumpAndSettle();
    key.currentState!.sayNow('four');
    await tester.pumpAndSettle();
    expect(find.text('three'), findsNothing);
    expect(find.text('four'), findsOneWidget);
  });
}
