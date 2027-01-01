/// The settings, and the pages that their lines open.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/library/podcast_index_key.dart';
import 'package:podkast/src/ui/backup_screen.dart';
import 'package:podkast/src/ui/key_screen.dart';
import 'package:podkast/src/ui/podcasts_folder_screen.dart';
import 'package:podkast/src/ui/settings_screen.dart';
import 'package:podkast/src/ui/storage_screen.dart';
import 'package:podkast/src/ui/subscriptions_screen.dart';
import 'package:podkast/src/ui/tips/tips_screen.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_storage/settings.dart';

import '../support/app_harness.dart';
import '../support/key_page.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'each line opens its page',
    (tester) async {
      await pumpApp(
        tester,
        app: screenAlone(const SettingsScreen()),
      );
      for (final (line, page) in const [
        ('Tips', TipsScreen),
        ('API key', KeyScreen),
        ('Import and export subscriptions', SubscriptionsScreen),
        ('Backup and restore', BackupScreen),
        ('Storage', StorageScreen),
        ('Podcasts folder', PodcastsFolderScreen),
      ]) {
        await tester.ensureVisible(find.text(line));
        await settle(tester);
        await tester.tap(find.text(line));
        // Not pumpAndSettle: the animations of the tips never end.
        await settle(tester);
        expect(find.byType(page), findsOneWidget);
        await tester.pageBack();
        await settle(tester);
        expect(find.byType(page), findsNothing);
      }
    },
  );

  testWidgets(
    'the settings show the sources of the data',
    (tester) async {
      await pumpApp(
        tester,
        app: screenAlone(const SettingsScreen()),
      );
      expect(find.text('Sources'), findsOneWidget);
      expect(
        find.textContaining('podcastindex.org'),
        findsOneWidget,
      );
      expect(
        find.textContaining('podcasts.apple.com'),
        findsOneWidget,
      );
      // At the end, after the version, as in Meteok.
      double top(String text) {
        return tester.getTopLeft(find.text(text)).dy;
      }

      expect(
        top('Podkast Dev dev'),
        greaterThan(top('Podcasts folder')),
      );
      expect(
        top('Sources'),
        greaterThan(top('Podkast Dev dev')),
      );
    },
  );

  testWidgets(
    'the settings give the lines of each category, kept for the next '
    'start',
    (tester) async {
      final app = await pumpApp(
        tester,
        app: screenAlone(const SettingsScreen()),
      );
      expect(find.text('1 line'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Lines for each category')).dy,
        greaterThan(tester.getTopLeft(find.text('On this phone')).dy),
      );
      await tester.ensureVisible(find.text('Lines for each category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lines for each category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2 lines'));
      await tester.pumpAndSettle();
      expect(find.text('2 lines'), findsOneWidget);
      expect(
        app.settings.values,
        {
          const SettingKey('library.categoryLines'): 'two',
        },
      );
    },
  );

  testWidgets(
    'entered in the settings, then removed',
    (tester) async {
      final storage = MemorySecretStorage();
      final store = PodcastIndexKeyStore(storage);
      await pumpApp(
        tester,
        app: screenAlone(const SettingsScreen()),
        podcastIndexKey: store,
      );
      expect(
        find.text('Podcast Index: not set'),
        findsOneWidget,
      );

      await tester.tap(find.text('API key'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'API key'),
        'KEY',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'API secret'),
        'secret',
      );
      await tapSave(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(
        find.text('Podcast Index: set'),
        findsOneWidget,
      );
      expect(store.credentials?.apiKey.value, 'KEY');
      expect(
        storage.values.values,
        containsAll(['KEY', 'secret']),
      );

      await tester.tap(find.text('API key'));
      await tester.pumpAndSettle();
      // The message of the save is over the button for a time.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tapRemove(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.text('Podcast Index: not set'),
        findsOneWidget,
      );
      expect(storage.values, isEmpty);
    },
  );
}
