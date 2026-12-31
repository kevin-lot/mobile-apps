import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/slow_loading.dart';
import 'package:meteok/src/ui/long_wait.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:shared_storage/settings.dart';

void main() {
  Widget wait({
    required bool slow,
    required bool waiting,
    bool onScreen = true,
    int? run = 0,
  }) {
    return ProviderScope(
      overrides: [
        slowLoadingProvider.overrideWith(() => SlowLoading(MemorySettings(), slow)),
      ],
      child: MaterialApp(
        home: TickerMode(
          enabled: onScreen,
          child: LongWait(
            builder: (context, {required held}) => Text(held ? 'wait' : 'data'),
            run: run,
            waiting: waiting,
          ),
        ),
        localizationsDelegates: meteokTextsDelegates,
      ),
    );
  }

  const almost = Duration(milliseconds: 3900);
  const rest = Duration(milliseconds: 200);

  testWidgets(
    'off: it ends with its data',
    (tester) async {
      await tester.pumpWidget(wait(slow: false, waiting: true));
      expect(find.text('wait'), findsOneWidget);
      await tester.pumpWidget(wait(slow: false, waiting: false));
      expect(find.text('data'), findsOneWidget);
    },
  );

  testWidgets(
    'on: at least 4 seconds, also with data at once',
    (tester) async {
      await tester.pumpWidget(wait(slow: true, waiting: false));
      await tester.pump(almost);
      expect(find.text('wait'), findsOneWidget);
      await tester.pump(rest);
      expect(find.text('data'), findsOneWidget);
    },
  );

  testWidgets(
    'on: a longer wait gets no more time',
    (tester) async {
      await tester.pumpWidget(wait(slow: true, waiting: true));
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('wait'), findsOneWidget);
      await tester.pumpWidget(wait(slow: true, waiting: false));
      expect(find.text('data'), findsOneWidget);
    },
  );

  testWidgets(
    'on: the time out of the screen does not count',
    (tester) async {
      await tester.pumpWidget(
        wait(
          onScreen: false,
          slow: true,
          waiting: false,
        ),
      );
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('wait'), findsOneWidget);
      await tester.pumpWidget(wait(slow: true, waiting: false));
      await tester.pump(almost);
      expect(find.text('wait'), findsOneWidget);
      await tester.pump(rest);
      expect(find.text('data'), findsOneWidget);
    },
  );

  testWidgets(
    'on: each start counts again',
    (tester) async {
      await tester.pumpWidget(
        wait(
          run: null,
          slow: true,
          waiting: false,
        ),
      );
      expect(find.text('data'), findsOneWidget);
      await tester.pumpWidget(wait(slow: true, waiting: false));
      await tester.pump(almost);
      expect(find.text('wait'), findsOneWidget);
      await tester.pump(rest);
      expect(find.text('data'), findsOneWidget);
    },
  );
}
