import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/load_failed.dart';

void main() {
  testWidgets('tells what failed, and tries again', (tester) async {
    var tries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: LoadFailed(onRetry: () => tries++, text: 'Can’t load it.'),
      ),
    );
    expect(find.text('Can’t load it.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(tries, 1);
  });
}
