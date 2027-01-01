/// Finding podcasts: trending, search, opening one.
library;

import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/ui/app_logo.dart';
import 'package:podkast/src/ui/artwork.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/spinning_refresh.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';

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
    'browses trending, searches, subscribes, and opens the podcast from the list',
    (
      tester,
    ) async {
      final directory = FakeDirectory();
      await pumpApp(tester, directory: directory);
      await openFindPodcasts(tester);

      // A section title of the design system.
      expect(
        find.widgetWithText(SectionHeading, 'Trending'),
        findsOneWidget,
      );
      expect(
        find.text('Trending Show'),
        findsOneWidget,
      );
      // Nothing is playing yet, so there is no mini player.
      expect(
        find.byType(LinearProgressIndicator),
        findsNothing,
      );

      await tester.enterText(find.byType(SearchBar), 'nothing');
      await waitForSearch(tester);
      expect(
        find.text('No podcasts found for “nothing”.'),
        findsOneWidget,
      );

      await findDartWeekly(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
      await tester.pumpAndSettle();
      await tester.pageBack(); // → Find podcasts
      await tester.pumpAndSettle();
      await tester.pageBack(); // → the podcast list
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dart Weekly').first);
      await tester.pumpAndSettle();
      expect(directory.searches, ['nothing', 'dart']);
      expect(
        find.text('Null safety deep dive'),
        findsOneWidget,
      );
      expect(
        find.text('20 Nov 2026 · 42 min'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'a podcast page is read-only from Find podcasts, full from the podcast list',
    (
      tester,
    ) async {
      final app = await pumpApp(tester);
      final playback = app.playback;
      await openFindPodcasts(tester);
      // No subscribe button in the results: subscribing is on the page.
      expect(
        find.byTooltip('Subscribe'),
        findsNothing,
      );

      await tester.tap(find.text('Trending Show'));
      await tester.pumpAndSettle();
      const hint = 'Subscribe, then open it from your podcasts to play or download episodes.';
      // Opened from Find podcasts: episodes are for information only...
      expect(find.text(hint), findsOneWidget);
      expect(find.byTooltip('Play'), findsNothing);
      expect(find.byTooltip('More'), findsNothing);
      // Nothing gets played here: no button of played that stays off.
      expect(find.text('Hide played'), findsNothing);
      await tester.episode('Null safety deep dive').tap();
      expect(playback.calls, isEmpty);

      // ...even once subscribed.
      await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
      await tester.pumpAndSettle();
      expect(app.subscriptions.podcasts, hasLength(1));
      expect(find.byTooltip('Play'), findsNothing);
      expect(find.text(hint), findsOneWidget);

      // Opened from On air: every action.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dart Weekly').first);
      await tester.pumpAndSettle();
      expect(find.text(hint), findsNothing);
      expect(find.byTooltip('Play'), findsNWidgets(2));
      expect(find.byTooltip('More'), findsNWidgets(2));
      // A whole podcast is no download: the selection downloads many.
      expect(
        find.byTooltip('Save to phone'),
        findsNothing,
      );
      expect(find.text('Hide played'), findsOneWidget);

      // Unsubscribing makes this page read only, and ends the selection.
      await tester.episode('Null safety deep dive').longPress();
      expect(find.text('1 selected'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
      await tester.pumpAndSettle();
      expect(app.subscriptions.podcasts, isEmpty);
      expect(find.text('1 selected'), findsNothing);
      const unsubscribed = 'Subscribe to play or download episodes.';
      expect(find.text(unsubscribed), findsOneWidget);
      expect(find.byTooltip('Play'), findsNothing);
      expect(find.byTooltip('More'), findsNothing);
      await tester.episode('Null safety deep dive').tap();
      expect(playback.calls, isEmpty);

      // A new subscription gives the actions back, here too.
      await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
      await tester.pumpAndSettle();
      expect(find.text(unsubscribed), findsNothing);
      expect(find.byTooltip('Play'), findsNWidgets(2));
      await tester.episode('Null safety deep dive').tap();
      expect(playback.calls, ['playEpisode 1']);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Subscribed'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.textContaining('No podcasts yet'),
        findsOneWidget,
      );
    },
  );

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
      await pumpApp(tester, directory: directory);
      await openFindPodcasts(tester);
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
    'Find podcasts shows the stored Trending at once, offline too',
    (
      tester,
    ) async {
      final directory = FakeDirectory();
      await pumpApp(tester, directory: directory);
      await openFindPodcasts(tester);
      expect(
        find.text('Trending Show'),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      directory.offline = true;
      await openFindPodcasts(tester);
      expect(
        find.text('Trending Show'),
        findsOneWidget,
      );
      expect(
        find.byIcon(Icons.cloud_off),
        findsNothing,
      );
      // Read less than an hour ago: not asked again.
      expect(directory.trendingCalls, 1);
    },
  );

  testWidgets(
    'Trending that fails says so, and a new try asks again',
    (
      tester,
    ) async {
      final directory = FakeDirectory()..offline = true;
      await pumpApp(tester, directory: directory);
      await openFindPodcasts(tester);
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
        directory: FakeDirectory(trends: const []),
      );
      await tester.tap(find.byTooltip('Find podcasts'));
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

  /// Long enough for a page to open: the loader turns, so nothing settles.
  Future<void> pumpWait(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets(
    'one loader shows the wait of Trending and of a search',
    (
      tester,
    ) async {
      final trending = Completer<void>();
      final directory = FakeDirectory()..slow = trending.future;
      await pumpApp(tester, directory: directory);
      await tester.tap(find.byTooltip('Find podcasts'));
      await pumpWait(tester);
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
      await pumpWait(tester);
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
        feedFetcher: FakeFeedFetcher()..slow = feed.future,
      );
      await openFindPodcasts(tester);
      await tester.tap(find.text('Dart Weekly'));
      await pumpWait(tester);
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

  group(
    'search',
    () {
      testWidgets(
        'a failed search tells why, and a new try searches again',
        (
          tester,
        ) async {
          final directory = _FailingSearch(const BadStatus(StatusCode.unauthorized));
          await pumpApp(tester, directory: directory);
          await openFindPodcasts(tester);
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
          await pumpApp(tester, directory: directory);
          await openFindPodcasts(tester);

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
          await pumpApp(tester, directory: directory);
          await openFindPodcasts(tester);

          await tester.enterText(find.byType(SearchBar), 'da');
          await waitForSearch(tester);
          expect(directory.searches, isEmpty);
          expect(find.text('Trending'), findsOneWidget);
        },
      );
    },
  );
}
