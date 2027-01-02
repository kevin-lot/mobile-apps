import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/slow_loading.dart';
import 'package:meteok/src/ui/places_screen.dart';
import 'package:meteok/src/ui/settings_screen.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_storage/settings.dart';
import 'package:shared_testing/support/real_time_tester.dart';

import '../support/meteok.dart';

void main() {
  setUpMeteok();

  testWidgets(
    'the line of the keys tells which ones are set',
    (tester) async {
      final keys = ApiKeyStore.portal(MemorySecretStorage());
      final rainbowKeys = ApiKeyStore.rainbow(MemorySecretStorage());
      await tester.pumpWidget(
        app(
          keys: keys,
          rainbowKeys: rainbowKeys,
          screen: const SettingsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Rainbow: not set · Météo-France: not set'),
        findsOneWidget,
      );
      await keys.save('a-key');
      await tester.pumpAndSettle();
      expect(
        find.text('Rainbow: not set · Météo-France: set'),
        findsOneWidget,
      );
      await rainbowKeys.save('a-key');
      await tester.pumpAndSettle();
      expect(
        find.text('Rainbow: set · Météo-France: set'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the line of the places tells their number, and opens their page',
    (tester) async {
      final store = await tester.inRealTime(() => saved([home]));
      await tester.pumpWidget(app(places: store, screen: const SettingsScreen()));
      await tester.pumpAndSettle();
      expect(find.text('1 place'), findsOneWidget);
      await tester.tap(find.text('Saved places'));
      await tester.pumpAndSettle();
      expect(find.byType(PlacesScreen), findsOneWidget);
    },
  );

  testWidgets(
    'the sources of the data',
    (
      tester,
    ) async {
      await tester.pumpWidget(app(screen: const SettingsScreen()));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Plan IGN'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Powered by Rainbow.ai'),
        findsOneWidget,
      );
      expect(
        find.textContaining('OpenStreetMap contributors'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the switch of the settings: off at first, then kept',
    (
      tester,
    ) async {
      final settings = MemorySettings();
      await tester.pumpWidget(app(screen: const SettingsScreen(), settings: settings));
      await tester.pumpAndSettle();
      bool isOn() {
        return tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value;
      }

      expect(isOn(), isFalse);
      await tester.tap(find.text('Slow loading'));
      await tester.pumpAndSettle();
      expect(isOn(), isTrue);
      expect(
        await SlowLoading.stored(settings),
        isTrue,
      );
    },
  );
}
