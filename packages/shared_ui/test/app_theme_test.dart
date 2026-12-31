import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/layout.dart';

void main() {
  test(
    'only the colors change from an app to another',
    () {
      for (final brightness in Brightness.values) {
        final theme = appTheme(
          brightness: brightness,
          seed: Colors.teal,
        );
        expect(
          theme.colorScheme,
          ColorScheme.fromSeed(
            brightness: brightness,
            seedColor: Colors.teal,
          ),
        );
        expect(
          theme.pageTransitionsTheme,
          pageTransitions,
        );
        expect(theme.tooltipTheme, tooltips);
        expect(theme.bottomSheetTheme, sheetTheme);
        expect(
          theme.navigationBarTheme.height,
          bottomBarHeight,
        );
        // A value: two themes of one seed are equal.
        expect(
          theme,
          appTheme(
            brightness: brightness,
            seed: Colors.teal,
          ),
        );
      }
    },
  );

  testWidgets(
    'the color of the app stays under other colors',
    (tester) async {
      final theme = appTheme(brightness: .light, seed: Colors.teal);
      late Color brand;
      await tester.pumpWidget(
        Theme(
          data: theme.copyWith(colorScheme: .fromSeed(seedColor: Colors.orange)),
          child: Builder(
            builder: (context) {
              brand = AppColors.of(context).brand;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(brand, theme.colorScheme.primary);
    },
  );

  group(
    'page transitions',
    () {
      Widget app({bool reduceMotion = false}) {
        return MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
            child: child ?? const SizedBox(),
          ),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(body: Text('Next')),
                ),
              ),
              child: const Text('open'),
            ),
          ),
          theme: appTheme(brightness: .light, seed: Colors.teal),
        );
      }

      testWidgets(
        'the new screen comes from the right',
        (tester) async {
          await tester.pumpWidget(app());
          await tester.tap(find.text('open'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(
            tester.getTopLeft(find.text('Next')).dx,
            greaterThan(0),
          );

          await tester.pumpAndSettle();
          expect(
            tester.getTopLeft(find.text('Next')).dx,
            0,
          );
        },
      );

      testWidgets(
        'without animations, it is in place at once',
        (tester) async {
          await tester.pumpWidget(app(reduceMotion: true));
          await tester.tap(find.text('open'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(
            tester.getTopLeft(find.text('Next')).dx,
            0,
          );
        },
      );

      // The screen below moves only with a builder that has a delegate.
      testWidgets(
        'without animations, the screen below does not move',
        (
          tester,
        ) async {
          final delegated = const ReducibleTransitions(FadeForwardsPageTransitionsBuilder()).delegatedTransition;
          const below = SizedBox();
          Future<Widget?> belowWith({required bool reduceMotion}) async {
            Widget? built;
            await tester.pumpWidget(
              MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(disableAnimations: reduceMotion),
                  child: Builder(
                    builder: (context) {
                      built = delegated?.call(
                        context,
                        kAlwaysCompleteAnimation,
                        const AlwaysStoppedAnimation(0.5),
                        false,
                        below,
                      );
                      return const SizedBox();
                    },
                  ),
                ),
              ),
            );
            return built;
          }

          expect(
            await belowWith(reduceMotion: true),
            same(below),
          );
          expect(
            await belowWith(reduceMotion: false),
            isNot(same(below)),
          );
        },
      );
    },
  );
}
