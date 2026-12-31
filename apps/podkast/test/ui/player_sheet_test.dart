import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/providers/services.dart';
import 'package:podkast/src/ui/layout.dart';
import 'package:podkast/src/ui/player/player_sheet.dart';

import '../support/fakes.dart';

/// Where the top of a sheet is.
extension type const _SheetTop._(({double early, double settled}) _value) {
  const _SheetTop({
    required double early,
    required double settled,
  }) : this._((early: early, settled: settled));

  /// One frame after it opens.
  double get early {
    return _value.early;
  }

  double get settled {
    return _value.settled;
  }
}

void main() {
  group(
    'from the bottom',
    () {
      /// The top of the sheet one frame after it opens, and when it settles.
      Future<_SheetTop> openSheet(
        WidgetTester tester, {
        bool reduceMotion = false,
      }) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [playbackProvider.overrideWithValue(FakePlayback())],
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
                child: child ?? const SizedBox(),
              ),
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push(
                    const PlayerSheet(
                      dock: PlayerDock.bottom,
                      screen: Text('Sheet'),
                    ).route(context),
                  ),
                  child: const Text('open'),
                ),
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

      testWidgets(
        'the sheet slides up',
        (tester) async {
          final _SheetTop(:early, :settled) = await openSheet(tester);
          expect(early, greaterThan(settled));
        },
      );

      testWidgets(
        'without animations, the sheet is in place at once',
        (
          tester,
        ) async {
          final _SheetTop(:early, :settled) = await openSheet(tester, reduceMotion: true);
          expect(early, settled);
        },
      );
    },
  );
}
