import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/place_name.dart';
import 'package:meteok/src/saved_places.dart';
import 'package:meteok/src/ui/places_screen.dart';
import 'package:shared_testing/support/real_time_tester.dart';

import '../support/meteok.dart';
import '../support/places.dart';

void main() {
  setUpMeteok();

  testWidgets(
    'the page renames and removes the places, and adds none',
    (
      tester,
    ) async {
      final store = await tester.inRealTime(() => saved([home]));
      await tester.pumpWidget(app(places: store, screen: const PlacesScreen()));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Bordeaux'), findsOneWidget);

      // Only the button renames: a tap on the row does nothing.
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.byTooltip('Rename the place'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Work');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(store.places.single.name, 'Work');
      expect(find.text('Work'), findsOneWidget);

      await tester.drag(find.text('Work'), const Offset(-700, 0));
      await tester.pumpAndSettle();
      expect(store.places, isEmpty);
      expect(
        find.textContaining('No saved place yet'),
        findsOneWidget,
      );
      expect(find.text('Add a place'), findsNothing);
    },
  );

  testWidgets(
    'a long press moves a place',
    (tester) async {
      final work = SavedPlace(
        name: PlaceName('Work'),
        place: placeAt(latitude: 45.76, longitude: 4.84),
        town: TownName('Lyon'),
      );
      final store = await tester.inRealTime(() => saved([home, work]));
      await tester.pumpWidget(app(places: store, screen: const PlacesScreen()));
      await tester.pumpAndSettle();

      final gesture = await tester.startGesture(tester.getCenter(find.text('Home')));
      await tester.pump(const Duration(milliseconds: 600));
      for (var step = 0; step < 4; step++) {
        await gesture.moveBy(const Offset(0, 30));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(store.places, [work, home]);
    },
  );
}
