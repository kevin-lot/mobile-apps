import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/slow_loading.dart';
import 'package:meteok/src/ui/place_search_screen.dart';

import '../support/meteok.dart';

void main() {
  setUpMeteok();

  testWidgets(
    'the search tells a name with no town, and a failure',
    (
      tester,
    ) async {
      var fails = true;
      await tester.pumpWidget(
        app(
          screen: const PlaceSearchScreen(),
          towns: () => fails ? http.Response('', 500) : http.Response('[]', 200),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Bzz');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(
        find.textContaining("Can't search the towns"),
        findsOneWidget,
      );
      fails = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(
        find.text('No town in France with this name.'),
        findsOneWidget,
      );

      // No longer a search.
      await tester.enterText(find.byType(TextField), '');
      await tester.pumpAndSettle();
      expect(
        find.text('No town in France with this name.'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'slow loading: the bar of the search stays 4 seconds',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        app(
          screen: const PlaceSearchScreen(),
          slow: true,
          towns: () => http.Response('[]', 200),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Bzz');
      await tester.pump(PlaceSearchScreen.pause);
      await tester.pump();
      expect(
        find.text('No town in France with this name.'),
        findsOneWidget,
      );
      expect(
        find.byType(LinearProgressIndicator),
        findsOneWidget,
      );
      await tester.pump(SlowLoading.shortest);
      await tester.pumpAndSettle();
      expect(
        find.byType(LinearProgressIndicator),
        findsNothing,
      );
    },
  );
}
