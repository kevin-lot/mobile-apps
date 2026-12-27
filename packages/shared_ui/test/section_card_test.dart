import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/blinking_target.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/section_card.dart';

void main() {
  final runs = <String>[];
  setUp(runs.clear);

  Future<void> open(WidgetTester tester, {bool isTarget = false}) {
    CardButton button(String label, {bool main = false}) => CardButton(
      icon: Icons.save_outlined,
      label: label,
      main: main,
      onPressed: () => runs.add(label),
    );
    return tester.pumpWidget(
      MaterialApp(
        theme: appTheme(brightness: .light, seed: Colors.deepPurple),
        home: CardPage(
          title: 'Lists',
          children: [
            SectionCard(
              isTarget: isTarget,
              points: const [
                CardPoint('Fast'),
                CardPoint('No color', included: false),
              ],
              text: 'Two things.',
              title: 'With a pen',
              children: [button('Write', main: true), button('Read')],
            ),
            SectionCard(
              text: null,
              title: 'With a machine',
              children: [button('Print')],
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('the title of a card is larger than its text, and the buttons '
      'have the same width', (tester) async {
    await open(tester);
    final styles = TextTheme.of(tester.element(find.text('With a pen')));
    expect(
      tester.widget<Text>(find.text('With a pen')).style,
      styles.titleMedium,
    );
    expect(
      tester.widget<Text>(find.text('Two things.')).style?.fontSize,
      lessThan(styles.titleMedium?.fontSize ?? 0),
    );
    final write = find.widgetWithText(FilledButton, 'Write');
    final read = find.widgetWithText(OutlinedButton, 'Read');
    expect(tester.getSize(write).width, tester.getSize(read).width);
    await tester.tap(write);
    await tester.tap(read);
    await tester.tap(find.text('Print'));
    expect(runs, ['Write', 'Read', 'Print']);
  });

  testWidgets('the check has the color of the app, the cross is grey', (
    tester,
  ) async {
    await open(tester);
    final context = tester.element(find.text('Fast'));
    Color? colorOf(IconData icon) =>
        tester.widget<Icon>(find.byIcon(icon)).color;
    expect(colorOf(Icons.check), AppColors.of(context).brand);
    expect(colorOf(Icons.close), ColorScheme.of(context).onSurfaceVariant);
  });

  testWidgets('the cards have the margin of the screen; only the target '
      'blinks', (tester) async {
    await open(tester, isTarget: true);
    final card = find.byType(SectionCard).first;
    expect(tester.getTopLeft(card).dx, screenMargin);
    expect(
      find.descendant(matching: find.byType(BlinkingTarget), of: card),
      findsOneWidget,
    );
    expect(find.byType(BlinkingTarget), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
