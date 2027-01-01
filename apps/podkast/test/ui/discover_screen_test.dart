/// Find podcasts: Trending, the search, and the card of the key.
library;

import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/library/podcast_index_key.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/ui/app_logo.dart';
import 'package:podkast/src/ui/artwork.dart';
import 'package:podkast/src/ui/discover_screen.dart';
import 'package:podkast/src/ui/key_screen.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_ui/setup_card.dart';
import 'package:shared_ui/spinning_refresh.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';
import '../support/key_page.dart';

/// Each search fails with [error], while it is set.
class _FailingSearch extends FakeDirectory {
  _FailingSearch(this.failure);

  SourceFailure? failure;

  @override
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max = 30,
  }) async {
    final failure = this.failure;
    if (failure == null) return super.search(term, max: max);
    searches.add(term);
    return Err(failure);
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'search results tell copies apart: episodes, last episode, '
    'host, and the directories that found them',
    (tester) async {
      final last = DateTime.utc(2026, 11, 25, 12);
      final directory = FakeDirectory(
        results: [
          Podcast(
            author: 'France Inter',
            episodeCount: 147,
            feedUrl: FeedUrl(
              Uri.parse(
                'https://www.radiofrance-podcast.net/a.xml',
              ),
            ),
            foundBy: const {DirectorySource.apple, DirectorySource.podcastIndex},
            lastEpisodeAt: last,
            title: 'Affaires sensibles',
          ),
          Podcast(
            episodeCount: 750,
            feedUrl: FeedUrl(
              Uri.parse(
                'https://www.spreaker.com/show/1/episodes/feed',
              ),
            ),
            foundBy: const {DirectorySource.podcastIndex},
            lastEpisodeAt: last,
            title: 'Affaires sensibles',
          ),
        ],
      );
      await pumpApp(
        tester,
        app: screenAlone(const DiscoverScreen()),
        directory: directory,
      );
      await tester.enterText(find.byType(SearchBar), 'affaires');
      await waitForSearch(tester);

      expect(
        find.text('147 episodes · 25 Nov 2026 · radiofrance-podcast.net'),
        findsOneWidget,
      );
      expect(
        find.text('750 episodes · 25 Nov 2026 · spreaker.com'),
        findsOneWidget,
      );
      expect(find.text('Apple'), findsOneWidget);
      expect(
        find.text('Podcast Index'),
        findsNWidgets(2),
      );
    },
  );

  testWidgets(
    'Trending that fails says so, and a new try asks again',
    (
      tester,
    ) async {
      final directory = FakeDirectory()..offline = true;
      await pumpApp(
        tester,
        app: screenAlone(const DiscoverScreen()),
        directory: directory,
      );
      expect(
        find.text('Can’t reach the podcast directory.'),
        findsOneWidget,
      );
      expect(
        find.byIcon(Icons.cloud_off),
        findsOneWidget,
      );

      directory.offline = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(
        find.text('Trending Show'),
        findsOneWidget,
      );
      expect(directory.trendingCalls, 2);
    },
  );

  testWidgets(
    'Trending with no podcast says so',
    (tester) async {
      await pumpApp(
        tester,
        app: screenAlone(const DiscoverScreen()),
        directory: FakeDirectory(trends: const []),
      );
      await settle(tester);
      expect(
        find.text('Nothing trending right now.'),
        findsOneWidget,
      );
      expect(
        find.byType(AppLogo).hitTestable(),
        findsNothing,
      );
    },
  );

  /// The loader is down at its place, with [mark] in it.
  void expectLoader(
    WidgetTester tester,
    Type mark,
  ) {
    expect(
      find.bySemanticsLabel('Updating'),
      findsOneWidget,
    );
    expect(
      find.byType(CircularProgressIndicator),
      findsNothing,
    );
    final disc = find.descendant(
      matching: find.byType(mark),
      of: find.bySemanticsLabel('Updating'),
    );
    expect(
      tester.getSize(disc),
      const Size.square(SpinningRefresh.size),
    );
  }

  testWidgets(
    'one loader shows the wait of Trending and of a search',
    (
      tester,
    ) async {
      final trending = Completer<void>();
      final directory = FakeDirectory()..slow = trending.future;
      await pumpApp(
        tester,
        app: screenAlone(const DiscoverScreen()),
        directory: directory,
        settles: false,
      );
      expectLoader(tester, AppLogo);

      trending.complete();
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Updating'),
        findsNothing,
      );
      expect(
        find.text('Trending Show'),
        findsOneWidget,
      );

      final search = Completer<void>();
      directory.slow = search.future;
      await tester.enterText(find.byType(SearchBar), 'dart');
      await settle(tester);
      expectLoader(tester, AppLogo);

      search.complete();
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Updating'),
        findsNothing,
      );
      expect(find.text('Dart Weekly'), findsOneWidget);
    },
  );

  testWidgets(
    'the artwork of a podcast shows the wait of its episodes',
    (
      tester,
    ) async {
      final feed = Completer<void>();
      await pumpApp(
        tester,
        app: screenAlone(const DiscoverScreen()),
        feedFetcher: FakeFeedFetcher()..slow = feed.future,
      );
      await tester.tap(find.text('Dart Weekly'));
      await settle(tester);
      expectLoader(tester, Artwork);

      feed.complete();
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Updating'),
        findsNothing,
      );
      expect(
        find.text('Null safety deep dive'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a failed search tells why, and a new try searches again',
    (
      tester,
    ) async {
      final directory = _FailingSearch(const BadStatus(StatusCode.unauthorized));
      await pumpApp(
        tester,
        app: screenAlone(const DiscoverScreen()),
        directory: directory,
      );
      await tester.enterText(find.byType(SearchBar), 'dart');
      await waitForSearch(tester);
      expect(
        find.text('Podcast Index refused your key.'),
        findsOneWidget,
      );

      directory.failure = const RequestRejected('No key.');
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('No key.'), findsOneWidget);
      expect(directory.searches, ['dart', 'dart']);

      directory.failure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Dart Weekly'), findsOneWidget);
    },
  );

  testWidgets(
    'fast typing sends a single request',
    (tester) async {
      final directory = FakeDirectory();
      await pumpApp(
        tester,
        app: screenAlone(const DiscoverScreen()),
        directory: directory,
      );

      for (final text in ['d', 'da', 'dar', 'dart']) {
        await tester.enterText(find.byType(SearchBar), text);
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(directory.searches, isEmpty); // Still typing.
      await waitForSearch(tester);
      expect(directory.searches, ['dart']);
    },
  );

  testWidgets(
    'fewer than 3 letters keeps trending, no request',
    (
      tester,
    ) async {
      final directory = FakeDirectory();
      await pumpApp(
        tester,
        app: screenAlone(const DiscoverScreen()),
        directory: directory,
      );

      await tester.enterText(find.byType(SearchBar), 'da');
      await waitForSearch(tester);
      expect(directory.searches, isEmpty);
      expect(find.text('Trending'), findsOneWidget);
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
      await pumpApp(
        tester,
        app: screenAlone(const DiscoverScreen()),
        directory: directory,
      );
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
      await pumpApp(
        tester,
        app: screenAlone(const DiscoverScreen()),
        podcastIndexKey: store,
      );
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

      // Above the results of a search too.
      await tester.enterText(find.byType(TextField), 'dart');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Results'), findsOneWidget);
      expect(find.byType(SetupCard), findsOneWidget);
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
          app: screenAlone(const DiscoverScreen()),
          directory: directory,
          podcastIndexKey: store,
        );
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
}
