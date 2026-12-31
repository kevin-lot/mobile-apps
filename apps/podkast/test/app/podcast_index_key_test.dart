/// The Podcast Index key, entered in the settings.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/library/podcast_index_key.dart';
import 'package:podkast/src/ui/key_screen.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_ui/setup_card.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'the settings show the sources of the data',
    (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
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
    'on its side with a large text, the key card scrolls',
    (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(800, 260);
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final directory = FakeDirectory()..trendingFailure = const NoPodcastIndexKey();
      await pumpApp(tester, directory: directory);
      await tester.tap(find.byTooltip('Find podcasts'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Enter the key'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enter the key'));
      await tester.pumpAndSettle();
      expect(find.byType(KeyScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a Trending list from before does not hide the card',
    (
      tester,
    ) async {
      final store = PodcastIndexKeyStore(MemorySecretStorage());
      await store.save(apiKey: 'KEY', apiSecret: 'secret');
      await pumpApp(tester, podcastIndexKey: store);
      await tester.tap(find.byTooltip('Find podcasts'));
      await tester.pumpAndSettle();
      expect(
        find.text('Trending Show'),
        findsOneWidget,
      );
      expect(find.byType(SetupCard), findsNothing);

      await store.clear();
      await tester.pumpAndSettle();
      expect(
        find.text('Trending Show'),
        findsOneWidget,
      );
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
    },
  );

  for (final (name, failure, text) in [
    ('no key', const NoPodcastIndexKey(), 'Enter your Podcast Index key'),
    (
      'a refused key',
      const BadStatus(StatusCode.unauthorized),
      'Podcast Index refused your key',
    ),
  ]) {
    testWidgets(
      '$name: a card opens the page of the key, then Trending shows',
      (tester) async {
        final store = PodcastIndexKeyStore(MemorySecretStorage());
        final directory = FakeDirectory()..trendingFailure = failure;
        if (failure is! NoPodcastIndexKey) {
          await store.save(apiKey: 'OLD', apiSecret: 'old');
        }
        await pumpApp(
          tester,
          directory: directory,
          podcastIndexKey: store,
        );
        await tester.tap(find.byTooltip('Find podcasts'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(text),
          findsOneWidget,
        );
        expect(find.text('Try again'), findsNothing);

        await tester.tap(find.text('Enter the key'));
        await tester.pumpAndSettle();
        expect(find.byType(KeyScreen), findsOneWidget);
        // Also with a refused key: the user needs a new one.
        expect(
          find.textContaining('website of Podcast Index'),
          findsOneWidget,
        );
        if (failure is! NoPodcastIndexKey) await tapRemove(tester);
        await tester.enterText(
          find.widgetWithText(TextField, 'API key'),
          'KEY',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'API secret'),
          'secret',
        );
        directory.trendingFailure = null;
        await tapSave(tester);
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(
          find.text('Trending Show'),
          findsOneWidget,
        );
        expect(find.textContaining(text), findsNothing);
      },
    );
  }

  testWidgets(
    'entered in the settings, then removed',
    (tester) async {
      final storage = MemorySecretStorage();
      final store = PodcastIndexKeyStore(storage);
      await pumpApp(tester, podcastIndexKey: store);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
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

/// Removes the key of the page, and answers yes to the question.
Future<void> tapRemove(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Remove'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Remove'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
  await tester.pumpAndSettle();
}

/// Saves the key and the secret of the page.
Future<void> tapSave(WidgetTester tester) async {
  // Save turns on with the texts.
  await tester.pump();
  await tester.ensureVisible(find.text('Save'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
}
