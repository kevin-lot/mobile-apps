import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/queue_flight.dart';

void main() {
  Widget app({bool reduceMotion = false}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(
          body: Column(
            children: [
              const FlightTarget(child: SizedBox.square(dimension: 40)),
              Builder(
                builder: (context) => TextButton(
                  onPressed: () => flyToPlayer(context, null),
                  child: const Text('Play next'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  final flight = find.byKey(const ValueKey('queue-flight'));

  testWidgets(
    'the artwork flies to the target, then goes',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.tap(find.text('Play next'));
      await tester.pump();
      expect(flight, findsOneWidget);

      await tester.pumpAndSettle();
      expect(flight, findsNothing);
    },
  );

  testWidgets(
    'without animations, no flight',
    (tester) async {
      await tester.pumpWidget(app(reduceMotion: true));
      await tester.tap(find.text('Play next'));
      await tester.pump();
      expect(flight, findsNothing);
    },
  );
}
