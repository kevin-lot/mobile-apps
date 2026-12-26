/// The Podcast Index key, entered in the settings.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/library/podcast_index_key.dart';
import 'package:podkast/src/ui/settings_screen.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_ui/settings.dart';
import 'package:shared_ui/setup_card.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('the settings show the sources of the data', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Sources'), findsOneWidget);
    expect(find.textContaining('podcastindex.org'), findsOneWidget);
    expect(find.textContaining('podcasts.apple.com'), findsOneWidget);
    // At the end, with only the version under them, as in Meteok.
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Sources'), greaterThan(top('Podcasts folder')));
    expect(top('Sources'), lessThan(top('Podkast Dev dev')));
  });

  testWidgets('on its side with a large text, the key card scrolls', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(800, 260);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final directory = FakeDirectory()
      ..trendingFailure = const NoPodcastIndexKey();
    await pumpApp(tester, directory: directory);
    await tester.tap(find.byTooltip('Find podcasts'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Enter the key'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enter the key'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a Trending list from before does not hide the card', (
    tester,
  ) async {
    final store = PodcastIndexKeyStore(MemorySecretStorage());
    await store.save(apiKey: 'KEY', apiSecret: 'secret');
    await pumpApp(tester, podcastIndexKey: store);
    await tester.tap(find.byTooltip('Find podcasts'));
    await tester.pumpAndSettle();
    expect(find.text('Trending Show'), findsOneWidget);
    expect(find.byType(SetupCard), findsNothing);

    await store.clear();
    await tester.pumpAndSettle();
    expect(find.text('Trending Show'), findsOneWidget);
    expect(find.byType(SetupCard), findsOneWidget);

    // Above the results of a search too, but not on the first page.
    await tester.enterText(find.byType(TextField), 'dart');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Results'), findsOneWidget);
    expect(find.byType(SetupCard), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(SetupCard), findsNothing);
  });

  for (final (name, failure, text) in [
    ('no key', const NoPodcastIndexKey(), 'Enter your Podcast Index key'),
    (
      'a refused key',
      const BadStatus(StatusCode.unauthorized),
      'Podcast Index refused your key',
    ),
  ]) {
    testWidgets(
      '$name: a card opens the line of the settings, then Trending shows',
      (tester) async {
        final store = PodcastIndexKeyStore(MemorySecretStorage());
        final directory = FakeDirectory()..trendingFailure = failure;
        if (failure is! NoPodcastIndexKey) {
          await store.save(apiKey: 'OLD', apiSecret: 'old');
        }
        await pumpApp(tester, directory: directory, podcastIndexKey: store);
        await tester.tap(find.byTooltip('Find podcasts'));
        await tester.pumpAndSettle();
        expect(find.textContaining(text), findsOneWidget);
        expect(find.text('Try again'), findsNothing);

        await tester.tap(find.text('Enter the key'));
        await tester.pumpAndSettle();
        expect(find.text('API secret'), findsNothing);
        expect(
          tester.widget<SettingsPage>(find.byType(SettingsPage)).target,
          SettingsScreen.podcastIndexKeyLine,
        );
        await tester.tap(find.byKey(SettingsScreen.podcastIndexKeyLine));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextField, 'API key'),
          'KEY',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'API secret'),
          'secret',
        );
        await tester.pump();
        directory.trendingFailure = null;
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Trending Show'), findsOneWidget);
        expect(find.textContaining(text), findsNothing);
      },
    );
  }

  testWidgets('entered in the settings, then removed', (tester) async {
    final storage = MemorySecretStorage();
    final store = PodcastIndexKeyStore(storage);
    await pumpApp(tester, podcastIndexKey: store);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Not set'), findsOneWidget);

    await tester.tap(find.text('Podcast Index key'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'API key'), 'KEY');
    await tester.enterText(
      find.widgetWithText(TextField, 'API secret'),
      'secret',
    );
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Set: search uses'), findsOneWidget);
    expect(store.credentials?.apiKey.value, 'KEY');
    expect(storage.values.values, containsAll(['KEY', 'secret']));

    await tester.tap(find.text('Podcast Index key'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Not set'), findsOneWidget);
    expect(storage.values, isEmpty);
  });
}
