/// The first screen: its bar, its list, its card, and a link that opens the app.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/library/library_order.dart';
import 'package:podkast/src/library/podcast_index_key.dart';
import 'package:podkast/src/library/share_link.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/ui/app_logo.dart';
import 'package:podkast/src/ui/motion.dart';
import 'package:podkast/src/ui/root_screen.dart';
import 'package:podkast/src/ui/shared_podcasts_screen.dart';
import 'package:shared_storage/secret_storage.dart';
import 'package:shared_testing/support/test_phone.dart';
import 'package:shared_ui/setup_card.dart';
import 'package:shared_ui/spinning_refresh.dart';

import '../support/app_harness.dart';
import '../support/fakes.dart';
import '../support/screen_alone.dart';

/// The titles of the podcasts, in their order.
List<String> gridTitles(WidgetTester tester) {
  return [
    for (final tile in tester.widgetList<Tooltip>(
      find.descendant(
        matching: find.byType(Tooltip),
        of: find.byType(GridView),
      ),
    ))
      if (tile.message case final message?) message.split(' · ').first,
  ];
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final nova = Podcast(
    feedUrl: FeedUrl(Uri.parse('https://nova.example/feed')),
    title: 'Nova',
  );

  Future<void> tapText(
    WidgetTester tester,
    String text,
  ) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> comeBack(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  for (final scale in const [1.5, 2.0]) {
    testWidgets(
      'font at $scale×: the empty library fits a phone',
      (tester) async {
        phone.size = const Size(412, 915);
        phone.textScale = scale;
        await pumpApp(
          tester,
          app: screenAlone(const RootScreen()),
        );
        expect(
          find.textContaining('No podcasts yet.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'one list: the logo, then the search and the settings in the bar',
    (
      tester,
    ) async {
      await pumpApp(
        tester,
        app: screenAlone(const RootScreen()),
      );

      expect(find.byType(NavigationBar), findsNothing);
      expect(
        find.byType(SegmentedButton<int>),
        findsNothing,
      );
      expect(find.byType(PageView), findsNothing);
      // No title: only the logo and the buttons, the settings last.
      expect(find.text('Podkast'), findsNothing);
      expect(find.text('Podcasts'), findsNothing);
      final places = [
        for (final part in [
          find.byType(AppLogo),
          find.byTooltip('Latest episodes'),
          find.byTooltip('Find podcasts'),
          find.byTooltip('Settings'),
        ])
          tester.getCenter(part).dx,
      ];
      expect(places, [...places]..sort());
      expect(
        find.byType(FloatingActionButton),
        findsNothing,
      );
      expect(
        find.textContaining('No podcasts yet'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the bar fits on a phone',
    (tester) async {
      phone.size = const Size(360, 780);

      await pumpApp(
        tester,
        app: screenAlone(const RootScreen()),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.byTooltip('Settings'),
        findsOneWidget,
      );
      expect(
        find.byTooltip('Find podcasts'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'one list: subscriptions and the folder, in order',
    (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        app: screenAlone(const RootScreen()),
        library: (db) => fakeLibrary(
          db: db,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      expect(gridTitles(tester), ['Archive Talk']);
      await app.subscriptions.subscribe(dartPodcast);
      await tester.pumpAndSettle();
      // In the order they came, wherever the episodes come from: the new
      // subscription at the end.
      expect(
        gridTitles(tester),
        ['Archive Talk', 'Dart Weekly'],
      );
    },
  );

  testWidgets(
    'a move stays: the next start reads it',
    (tester) async {
      final handle = tester.ensureSemantics();
      final app = await pumpApp(
        tester,
        app: screenAlone(const RootScreen()),
        library: (db) => fakeLibrary(
          db: db,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      await app.subscriptions.subscribe(dartPodcast);
      // Every tile came in: a tile that waits for its turn has no semantics.
      await tester.pump(EntranceStagger.window);
      await tester.pumpAndSettle();
      expect(
        gridTitles(tester),
        ['Archive Talk', 'Dart Weekly'],
      );

      // As TalkBack does it; a drag gives the same move.
      final node = find.semantics
          .byPredicate((node) => node.getSemanticsData().tooltip.startsWith('Dart Weekly'))
          .evaluate()
          .single;
      tester.binding.performSemanticsAction(
        SemanticsActionEvent(
          arguments: node.getSemanticsData().customSemanticsActionIds?.first,
          nodeId: node.id,
          type: SemanticsAction.customAction,
          viewId: tester.view.viewId,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        gridTitles(tester),
        ['Dart Weekly', 'Archive Talk'],
      );
      final next = LibraryOrderStore(app.db);
      await next.load();
      addTearDown(next.dispose);
      expect(next.positions[dartPodcast.feedUrl], 0);
      handle.dispose();
    },
  );

  testWidgets(
    'the folder card shows only when the folder needs it',
    (
      tester,
    ) async {
      await pumpApp(
        tester,
        app: screenAlone(const RootScreen()),
        // The card of the key is in Find podcasts only.
        podcastIndexKey: PodcastIndexKeyStore(MemorySecretStorage()),
        library: (db) => fakeLibrary(
          db: db,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      expect(find.byType(SetupCard), findsNothing);
      expect(find.text('Archive Talk'), findsWidgets);
    },
  );

  testWidgets(
    'the refresh disc is the whole icon, with no dark edge',
    (
      tester,
    ) async {
      await pumpApp(
        tester,
        app: screenAlone(const RootScreen()),
        library: (db) => fakeLibrary(
          db: db,
          scanner: FakeScanner(shows: [localShow]),
        ),
      );
      // While the finger pulls: the refresh of the fakes ends at once.
      final pull = await tester.startGesture(tester.getCenter(find.text('Archive Talk').first));
      for (var i = 0; i < 10; i++) {
        await pull.moveBy(const Offset(0, 20));
        await tester.pump();
      }

      final logo = find.descendant(
        matching: find.byType(AppLogo),
        of: find.byType(SpinningRefresh),
      );
      expect(
        tester.getSize(logo),
        const Size.square(SpinningRefresh.size),
      );
      final disc = tester.widget<Material>(
        find
            .ancestor(
              matching: find.byType(Material),
              of: logo,
            )
            .first,
      );
      expect(disc.color, AppLogo.color);
      await pull.up();
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'a link tapped starts the app on its podcasts',
    (tester) async {
      await pumpApp(
        tester,
        app: screenAlone(const RootScreen()),
        openedLink: FakeOpenedLink(writeShareLink([nova])),
      );
      expect(
        find.byType(SharedPodcastsScreen),
        findsOneWidget,
      );
      expect(find.text('Nova'), findsWidgets);
    },
  );

  testWidgets(
    'a link tapped while the app runs opens once',
    (tester) async {
      final link = FakeOpenedLink();
      await pumpApp(
        tester,
        app: screenAlone(const RootScreen()),
        openedLink: link,
      );
      expect(
        find.byType(SharedPodcastsScreen),
        findsNothing,
      );

      link.link = writeShareLink([nova]);
      await comeBack(tester);
      expect(
        find.byType(SharedPodcastsScreen),
        findsOneWidget,
      );

      await tapText(tester, 'Cancel');
      await comeBack(tester);
      expect(
        find.byType(SharedPodcastsScreen),
        findsNothing,
      );
    },
  );
}
