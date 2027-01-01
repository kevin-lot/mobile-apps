/// Finding podcasts: trending, search, opening one.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/section_heading.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';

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
}
