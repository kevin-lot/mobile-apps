import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/ui/keys_screen.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_ui/blinking_target.dart';

import '../support/key_page.dart';
import '../support/meteok.dart';

void main() {
  setUpMeteok();

  testWidgets(
    'the page of the keys: what each one gives, and where to get '
    'it',
    (tester) async {
      final keys = ApiKeyStore.portal(MemorySecretStorage());
      final rainbowKeys = ApiKeyStore.rainbow(MemorySecretStorage());
      await tester.pumpWidget(
        app(
          keys: keys,
          rainbowKeys: rainbowKeys,
          screen: const KeysScreen(),
        ),
      );
      await tester.pumpAndSettle();
      // Nothing blinks: the page has no target.
      expect(
        find.byType(BlinkingTarget),
        findsNothing,
      );
      for (final text in [
        'Rain of the next hour',
        'Temperature now',
        'Start the free plan',
        'subscribe to AROME and AROME-PI',
      ]) {
        expect(
          find.textContaining(text),
          findsOneWidget,
        );
      }
      expect(find.text('Remove'), findsNothing);

      await keys.save('a-key');
      await tester.pumpAndSettle();
      expect(find.text('Remove'), findsOneWidget);
      expect(
        find.textContaining('subscribe to AROME'),
        findsNothing,
      );
      expect(
        find.textContaining('Start the free plan'),
        findsOneWidget,
      );
      await rainbowKeys.save('a-key');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('website of'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'the key field keeps only what a header accepts',
    (tester) async {
      final keys = ApiKeyStore.portal(MemorySecretStorage());
      await tester.pumpWidget(app(keys: keys, screen: const KeysScreen()));
      await tester.pumpAndSettle();
      await tester.enterText(keyField(.portal), 'a-\u200bkey\u00e9 ');
      await tapSave(tester, .portal);
      expect(keys.key?.value, 'a-key');
    },
  );
}
