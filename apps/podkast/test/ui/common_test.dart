import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/common.dart';

void main() {
  group(
    'CountedTitle',
    () {
      Future<void> pump(
        WidgetTester tester, {
        int? count,
        String? tooltip,
      }) {
        return tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CountedTitle(
                count: count,
                style: const TextStyle(fontSize: 20),
                title: 'Subscriptions',
                tooltip: tooltip,
              ),
            ),
          ),
        );
      }

      testWidgets(
        'the count, with its tooltip',
        (tester) async {
          await pump(tester, count: 12, tooltip: 'Podcasts');
          expect(
            find.text('Subscriptions'),
            findsOneWidget,
          );
          expect(find.text('12'), findsOneWidget);
          expect(
            find.byTooltip('Podcasts'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'no count while unknown, and no tooltip',
        (tester) async {
          await pump(tester, tooltip: 'Podcasts');
          expect(
            find.text('Subscriptions'),
            findsOneWidget,
          );
          expect(find.byType(Tooltip), findsNothing);
        },
      );

      testWidgets(
        'a count without a tooltip',
        (tester) async {
          await pump(tester, count: 12);
          expect(find.text('12'), findsOneWidget);
          expect(find.byType(Tooltip), findsNothing);
        },
      );
    },
  );
}
