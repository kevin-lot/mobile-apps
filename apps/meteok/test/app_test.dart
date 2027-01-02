/// The paths of the user from one page to another, and what all the pages share.
library;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/saved_places.dart';
import 'package:meteok/src/ui/app_logo.dart';
import 'package:meteok/src/ui/map_frames.dart';
import 'package:meteok/src/ui/place_search_screen.dart';
import 'package:meteok/src/ui/rain_map.dart';
import 'package:meteok/src/ui/settings_screen.dart';
import 'package:meteok/src/ui/tips/tips_screen.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_storage/settings.dart';
import 'package:shared_testing/support/frames_tester.dart';
import 'package:shared_testing/support/real_time_tester.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/setup_card.dart';

import 'support/key_page.dart';
import 'support/meteok.dart';
import 'support/places.dart';

void main() {
  setUpMeteok();

  testWidgets(
    'a phone in French: the texts are in French',
    (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(
        find.text('Pluie dans 8 min'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Paramètres'));
      await tester.pumpAndSettle();
      expect(
        find.text('Langue du téléphone'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the design of the two apps: the theme, the bars, the tooltips',
    (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final root = tester.widget<MaterialApp>(find.byType(MaterialApp));
      for (final (theme, brightness) in [
        (root.theme, Brightness.light),
        (root.darkTheme, Brightness.dark),
      ]) {
        expect(
          theme,
          appTheme(
            brightness: brightness,
            seed: AppLogo.color,
          ),
        );
      }
      expect(
        tester.getSize(find.byType(NavigationBar)).height,
        bottomBarHeight,
      );

      final view = find
          .ancestor(
            matching: find.byType(Tooltip),
            of: find.text('+24 h'),
          )
          .last;
      final center = tester.getCenter(view);
      await tester.longPress(view);
      await tester.pumpAndSettle();
      // The label, then the tooltip above it.
      final words = find.text('+24 h');
      expect(words, findsNWidgets(2));
      final above = center.dy - (tooltips.verticalOffset ?? 0);
      expect(
        tester.getBottomLeft(words.last).dy,
        inInclusiveRange(above - 8, above),
      );
    },
  );

  testWidgets(
    'the key of Rainbow: no forecast without it',
    (tester) async {
      final keys = ApiKeyStore.rainbow(MemorySecretStorage());
      await tester.pumpWidget(app(rainbowKeys: keys));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Enter the Rainbow API key'),
        findsOneWidget,
      );
      expect(find.byType(RainMap), findsNothing);
      await tester.tap(find.text('Enter the key'));
      await tester.pumpAndSettle();
      expectTarget(.rainbow);
      // One for each service with no key.
      expect(
        find.textContaining('encrypted'),
        findsNWidgets(2),
      );
      await tester.enterText(keyField(.rainbow), ' a-key ');
      await tapSave(tester, .rainbow);
      expect(keys.key?.value, 'a-key');
      expect(
        find.textContaining('encrypted'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SetupCard), findsNothing);
      await pumpMap(tester);
      expect(
        find.text('Rain in 8 min'),
        findsOneWidget,
      );
      expect(rainTime, findsOneWidget);
    },
  );

  testWidgets(
    'the key of the portal: Remove, and no more rain on the map',
    (
      tester,
    ) async {
      final keys = ApiKeyStore.portal(MemorySecretStorage());
      await keys.save('a-key');
      await tester.pumpWidget(app(hours: dryDays, keys: keys));
      await tester.tap(find.text('+24 h'));
      await tester.pumpAndSettle();
      await pumpMap(tester);
      expect(rainTime, findsOneWidget);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(
        find.text('Rainbow: set · Météo-France: set'),
        findsOneWidget,
      );
      await tester.tap(find.text('API keys'));
      await tester.pumpAndSettle();
      final remove = find.text('Remove').last;
      await tester.scrollAndTap(remove);
      await tester.pumpAndSettle();
      expect(
        find.text('Remove the key of Météo-France?'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(keys.key, isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.text('Rainbow: set · Météo-France: not set'),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await pumpMap(tester);
      expect(rainTime, findsNothing);
      expect(find.byType(RainMap), findsOneWidget);
    },
  );

  testWidgets(
    'the button of the bar opens the settings',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      // The sources are in the settings, not on the map.
      expect(find.textContaining('IGN'), findsNothing);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(
        find.byType(SettingsScreen),
        findsOneWidget,
      );
      await tester.tap(find.text('Tips'));
      // Not pumpAndSettle: the animations never end.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(TipsScreen), findsOneWidget);
    },
  );

  testWidgets(
    'a new place: found by its name, saved, then shown',
    (
      tester,
    ) async {
      final store = SavedPlacesStore(MemorySettings());
      await tester.pumpWidget(
        app(
          places: store,
          towns: () => http.Response(
            '[{"nom":"Bordeaux","centre":{"type":"Point",'
            '"coordinates":[-0.5848,44.8624]},"codeDepartement":"33"}]',
            200,
          ),
        ),
      );
      await pumpMap(tester);
      await tester.tap(find.text('Paris'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add a place'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Bord');
      await tester.pump(PlaceSearchScreen.pause);
      await tester.pumpAndSettle();
      expect(
        find.text('Department 33'),
        findsOneWidget,
      );
      await tester.tap(find.text('Bordeaux'));
      await tester.pumpAndSettle();
      await pumpMap(tester);
      expect(
        find.byType(PlaceSearchScreen),
        findsNothing,
      );
      expect(find.text('Bordeaux'), findsOneWidget);
      expect(
        store.places.single.place,
        placeAt(latitude: 44.8624, longitude: -0.5848),
      );
      expect(
        MapCamera.of(tester.element(find.byType(MapFrames))).center.latitude,
        closeTo(44.8624, 0.01),
      );
    },
  );

  testWidgets(
    'the chosen place removed: back to Here',
    (tester) async {
      final store = await tester.inRealTime(() => saved([home]));
      await tester.pumpWidget(app(places: store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Paris'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saved places'));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Home'), const Offset(-700, 0));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Paris'), findsOneWidget);
      expect(find.text('Home'), findsNothing);
    },
  );
}
