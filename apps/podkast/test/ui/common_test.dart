import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/common.dart';

/// Where the top of a sheet is.
extension type const _SheetTop._(({double early, double settled}) _value) {
  const _SheetTop({required double early, required double settled})
    : this._((early: early, settled: settled));

  /// One frame after it opens.
  double get early => _value.early;

  double get settled => _value.settled;
}

void main() {
  group('CountedTitle', () {
    Future<void> pump(WidgetTester tester, {int? count, String? tooltip}) =>
        tester.pumpWidget(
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

    testWidgets('the count, with its tooltip', (tester) async {
      await pump(tester, count: 12, tooltip: 'Podcasts');
      expect(find.text('Subscriptions'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.byTooltip('Podcasts'), findsOneWidget);
    });

    testWidgets('no count while unknown, and no tooltip', (tester) async {
      await pump(tester, tooltip: 'Podcasts');
      expect(find.text('Subscriptions'), findsOneWidget);
      expect(find.byType(Tooltip), findsNothing);
    });

    testWidgets('a count without a tooltip', (tester) async {
      await pump(tester, count: 12);
      expect(find.text('12'), findsOneWidget);
      expect(find.byType(Tooltip), findsNothing);
    });
  });

  group('slideUpRoute', () {
    /// The top of the sheet one frame after it opens, and when it settles.
    Future<_SheetTop> openSheet(
      WidgetTester tester, {
      bool reduceMotion = false,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reduceMotion),
            child: child ?? const SizedBox(),
          ),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(slideUpRoute(context, (_) => const Text('Sheet'))),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final early = tester.getTopLeft(find.text('Sheet')).dy;
      await tester.pumpAndSettle();
      return _SheetTop(
        early: early,
        settled: tester.getTopLeft(find.text('Sheet')).dy,
      );
    }

    testWidgets('the sheet slides up', (tester) async {
      final _SheetTop(:early, :settled) = await openSheet(tester);
      expect(early, greaterThan(settled));
    });

    testWidgets('without animations, the sheet is in place at once', (
      tester,
    ) async {
      final _SheetTop(:early, :settled) = await openSheet(
        tester,
        reduceMotion: true,
      );
      expect(early, settled);
    });
  });
}
