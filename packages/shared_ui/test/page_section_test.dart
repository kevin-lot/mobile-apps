import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/blinking_target.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/page_section.dart';
import 'package:shared_ui/section_heading.dart';

void main() {
  final runs = <String>[];
  setUp(runs.clear);

  Future<void> open(
    WidgetTester tester, {
    bool isTarget = false,
  }) {
    SectionButton button(
      String label, {
      bool main = false,
    }) {
      return SectionButton(
        icon: Icons.save_outlined,
        label: label,
        main: main,
        onPressed: () => runs.add(label),
      );
    }

    return tester.pumpWidget(
      MaterialApp(
        home: SectionPage(
          title: 'Lists',
          children: [
            PageSection(
              isTarget: isTarget,
              points: const [
                SectionPoint('Fast'),
                SectionPoint('No color', included: false),
              ],
              text: 'Two things.',
              title: 'With a pen',
              children: [button('Write', main: true), button('Read')],
            ),
            PageSection(
              title: 'With a machine',
              children: [button('Print')],
            ),
          ],
        ),
        theme: appTheme(
          brightness: .light,
          seed: Colors.deepPurple,
        ),
      ),
    );
  }

  testWidgets(
    'the title is over its text, and the buttons have the same '
    'width',
    (tester) async {
      await open(tester);
      final title = find.widgetWithText(SectionHeading, 'With a pen');
      expect(
        tester.getBottomLeft(title).dy,
        lessThan(tester.getTopLeft(find.text('Two things.')).dy),
      );
      final write = find.widgetWithText(FilledButton, 'Write');
      final read = find.widgetWithText(OutlinedButton, 'Read');
      expect(
        tester.getSize(write).width,
        tester.getSize(read).width,
      );
      await tester.tap(write);
      await tester.tap(read);
      await tester.tap(find.text('Print'));
      expect(runs, ['Write', 'Read', 'Print']);
    },
  );

  testWidgets(
    'the check has the color of the app, the cross is grey',
    (
      tester,
    ) async {
      await open(tester);
      final context = tester.element(find.text('Fast'));
      Color? colorOf(IconData icon) {
        return tester.widget<Icon>(find.byIcon(icon)).color;
      }

      expect(
        colorOf(Icons.check),
        AppColors.of(context).brand,
      );
      expect(
        colorOf(Icons.close),
        ColorScheme.of(context).onSurfaceVariant,
      );
    },
  );

  testWidgets(
    'all is at the margin of the screen, on the background of the '
    'page: no card',
    (tester) async {
      await open(tester);
      for (final text in ['With a pen', 'Two things.']) {
        expect(
          tester.getTopLeft(find.text(text)).dx,
          screenMargin,
        );
      }
      expect(
        tester.getTopLeft(find.widgetWithText(FilledButton, 'Write')).dx,
        screenMargin,
      );
      final around = find.ancestor(
        matching: find.byType(Material),
        of: find.text('Two things.'),
      );
      // Only the page.
      expect(around, findsOneWidget);
    },
  );

  testWidgets(
    'only the target blinks, with its title',
    (tester) async {
      await open(tester, isTarget: true);
      expect(
        find.byType(BlinkingTarget),
        findsOneWidget,
      );
      expect(
        find.descendant(
          matching: find.text('With a pen'),
          of: find.byType(BlinkingTarget),
        ),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
    },
  );
}
