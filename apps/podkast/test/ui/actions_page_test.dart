import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/actions_page.dart';
import 'package:shared_ui/explanation.dart';
import 'package:shared_ui/layout.dart';

void main() {
  testWidgets('each section has its text and its buttons at the right', (
    tester,
  ) async {
    final runs = <String>[];
    PageAction action(String label, {bool main = false}) => PageAction(
      icon: Icons.save_outlined,
      label: label,
      main: main,
      onPressed: () => runs.add(label),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ActionsPage(
          header: const [Explanation('A list for your friends.')],
          sections: [
            ActionSection(
              actions: [action('Read'), action('Write', main: true)],
              text: 'Two things.',
              title: 'With a pen',
            ),
            ActionSection(
              actions: [action('Print')],
              text: 'One thing.',
              title: 'With a machine',
            ),
          ],
          title: 'Lists',
        ),
      ),
    );

    for (final text in [
      'A list for your friends.',
      'With a pen',
      'Two things.',
      'With a machine',
      'One thing.',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    final right = tester.getSize(find.byType(ActionsPage)).width - screenMargin;
    final write = find.widgetWithText(FilledButton, 'Write');
    final print = find.widgetWithText(OutlinedButton, 'Print');
    expect(tester.getRect(write).right, right);
    expect(tester.getRect(print).right, right);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Read'));
    await tester.tap(write);
    await tester.tap(print);
    expect(runs, ['Read', 'Write', 'Print']);
  });
}
