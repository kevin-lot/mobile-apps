import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/library_order.dart';
import 'package:podkast/src/library/podcast_stats.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/category.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/providers/feeds.dart';
import 'package:podkast/src/providers/services.dart';
import 'package:podkast/src/providers/state.dart';
import 'package:podkast/src/ui/category_heading.dart';
import 'package:podkast/src/ui/layout.dart';
import 'package:podkast/src/ui/motion.dart';
import 'package:podkast/src/ui/podcast_rows.dart';
import 'package:podkast/src/ui/podcast_tile.dart';
import 'package:podkast/src/ui/podcast_tile_marks.dart';
import 'package:podkast/src/ui/texts.dart';
import 'package:shared_storage/settings.dart';
import 'package:shared_testing/frames.dart';
import 'package:shared_testing/test_phone.dart';

import '../support/fakes.dart';

const _addZone = 'Drop here: new category';
const _deleteZone = 'Drop here: delete the category';

final _shows = [for (var i = 0; i < 12; i++) _show(i)];

final _tooltip = find.byWidgetPredicate((widget) => widget.runtimeType.toString() == '_TooltipBox');

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LibraryOrderStore order;
  late ValueNotifier<List<Podcast>> shown;

  /// The library as the store has it: `News: 0 1 / null: 2 3`.
  String library() {
    return [
      for (final LibrarySection(:category, :podcasts) in order.sections)
        '${category?.name.value}: '
            '${[for (final url in podcasts) _numberOf(url)].join(' ')}',
    ].join(' / ');
  }

  /// A library of [count] podcasts, with [categories] made of the first ones.
  Future<void> pumpRows(
    WidgetTester tester, {
    Map<String, List<int>> categories = const {},
    int count = 6,
    Map<FeedUrl, ListeningCounts> counts = const {},
    CategoryLines lines = CategoryLines.one,
    double side = 0,
    Size size = const Size(360, 800),
  }) async {
    phone.size = size;
    db = memoryDatabase();
    order = LibraryOrderStore(db);
    shown = ValueNotifier(_shows.take(count).toList());
    for (final podcast in shown.value) {
      await appendToLibrary(db, podcast.feedUrl);
    }
    await order.load();
    for (final MapEntry(:key, :value) in categories.entries) {
      final id = await order.addCategory(
        CategoryName(key),
        _shows[value.first].feedUrl,
      );
      for (final i in value.skip(1)) {
        await order.movePodcast(
          _shows[i].feedUrl,
          before: null,
          category: id,
        );
      }
    }
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      order.dispose();
      await db.close();
    });
    final settings = MemorySettings();
    await settings.setString(
      const SettingKey('library.categoryLines'),
      lines.name,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryOrderProvider.overrideWithValue(order),
          listeningCountsProvider.overrideWith((_) => Stream.value(counts)),
          playbackProvider.overrideWithValue(FakePlayback()),
          settingsProvider.overrideWithValue(settings),
        ],
        child: MaterialApp(
          home: Padding(
            padding: EdgeInsets.only(left: side),
            child: Scaffold(
              body: Consumer(
                builder: (context, ref, _) {
                  final sections = ref.watch(libraryOrderSectionsProvider);
                  return ValueListenableBuilder(
                    builder: (context, podcasts, _) => PodcastRows(
                      onOpen: (_) {},
                      onPhone: const {},
                      sections: [
                        for (final LibrarySection(:category, podcasts: urls) in sections)
                          PodcastSection(
                            category: category,
                            podcasts: [
                              for (final url in urls) ...podcasts.where((p) => p.feedUrl == url),
                            ],
                          ),
                      ],
                    ),
                    valueListenable: shown,
                  );
                },
              ),
              // As the player at the bottom.
              bottomNavigationBar: side > 0 ? null : const SizedBox(height: 82),
            ),
          ),
          localizationsDelegates: podkastTextsDelegates,
        ),
      ),
    );
    await _waitForEntrance(tester);
  }

  Finder tile(int i) {
    return find.byKey(ValueKey(_shows[i].feedUrl));
  }

  /// A long press at [from], then the finger goes to each of [stops].
  Future<TestGesture> drag(
    WidgetTester tester,
    Finder from,
    List<Offset> stops,
  ) async {
    final gesture = await tester.startGesture(tester.getCenter(from));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    for (final stop in stops) {
      await gesture.moveTo(stop);
      await tester.pump();
    }
    return gesture;
  }

  Future<void> lift(
    WidgetTester tester,
    TestGesture gesture,
  ) async {
    await gesture.up();
    await tester.pumpAndSettle();
  }

  group(
    'the size of the tiles',
    () {
      /// The tiles on the screen, with the part of the last one that shows.
      Future<double> columnsOn(
        WidgetTester tester,
        Size size, {
        double side = 0,
      }) async {
        await pumpRows(
          tester,
          count: 12,
          side: side,
          size: size,
        );
        final first = tester.getRect(find.byType(PodcastTile).first);
        return (size.width - side - 12) / (first.width + 12);
      }

      testWidgets(
        'a phone: 4 and a part of the next one',
        (tester) async {
          expect(
            await columnsOn(tester, const Size(360, 800)),
            closeTo(4.34, .02),
          );
        },
      );

      testWidgets(
        'a phone on its side, beside the player: 5 and a part',
        (
          tester,
        ) async {
          final columns = await columnsOn(
            tester,
            const Size(800, 360),
            side: PlayerDock.sideWidth,
          );
          expect(columns, closeTo(5.35, .02));
        },
      );
    },
  );

  testWidgets(
    'a space separates two categories, with none over the first',
    (
      tester,
    ) async {
      await pumpRows(
        tester,
        categories: {
          'News': [0, 1],
          'Tech': [2, 3],
        },
      );
      final names = find.byType(CategoryHeading);
      final rows = find.byType(GridView);
      expect(tester.getTopLeft(names.first).dy, 0);
      for (final i in [1, 2]) {
        expect(
          tester.getTopLeft(names.at(i)).dy - tester.getBottomLeft(rows.at(i - 1)).dy,
          8,
        );
      }
    },
  );

  testWidgets(
    'a long press lifts a tile and shows its title; the drag puts it '
    'at its new place',
    (tester) async {
      await pumpRows(tester);
      final third = tester.getCenter(tile(2));
      final gesture = await drag(tester, tile(0), []);
      expect(
        find.descendant(
          matching: find.text('Show 0'),
          of: _tooltip,
        ),
        findsOneWidget,
      );
      await gesture.moveTo(third);
      await tester.pump();
      // The others shift while the tile moves: Show 1 is now first.
      expect(
        tester.getCenter(tile(1)).dx,
        lessThan(60),
      );
      expect(library(), 'null: 0 1 2 3 4 5');
      await lift(tester, gesture);

      expect(library(), 'null: 1 2 0 3 4 5');
      expect(find.text(_addZone), findsNothing);
    },
  );

  testWidgets(
    'a drag puts a podcast in another category, and out of it',
    (
      tester,
    ) async {
      await pumpRows(
        tester,
        categories: {
          'News': [0, 1],
        },
      );
      await lift(
        tester,
        await drag(
          tester,
          tile(4),
          [tester.getCenter(tile(1))],
        ),
      );
      expect(library(), 'News: 0 4 1 / null: 2 3 5');

      await lift(
        tester,
        await drag(
          tester,
          tile(0),
          [tester.getCenter(tile(5))],
        ),
      );
      expect(library(), 'News: 4 1 / null: 2 3 0 5');
    },
  );

  testWidgets(
    'with all the podcasts in a category, one can still go out',
    (
      tester,
    ) async {
      await pumpRows(
        tester,
        categories: {
          'News': [0, 1],
        },
        count: 2,
      );
      expect(find.text('No category'), findsNothing);
      final gesture = await drag(tester, tile(0), []);
      await gesture.moveTo(tester.getCenter(find.text('No category')));
      await tester.pump();
      await lift(tester, gesture);
      expect(library(), 'News: 1 / null: 0');
    },
  );

  testWidgets(
    'a drop on the zone makes a category, and the user names it',
    (
      tester,
    ) async {
      await pumpRows(tester);
      final gesture = await drag(tester, tile(2), []);
      final zone = tester.getRect(find.text(_addZone));
      // Over the player: no row moves.
      expect(zone.top, greaterThan(800 - 82));
      await gesture.moveTo(zone.center);
      await tester.pump();
      await lift(tester, gesture);
      expect(
        library(),
        'New category: 2 / null: 0 1 3 4 5',
      );
      expect(find.text(_addZone), findsNothing);
      // The title of the lifted tile does not hide the field.
      expect(_tooltip, findsNothing);

      // The text is selected: the user types over it.
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(
        field.controller?.selection.textInside('New category'),
        'New category',
      );
      await tester.enterText(find.byType(TextField), ' Science ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(
        library(),
        'Science: 2 / null: 0 1 3 4 5',
      );
      expect(find.byType(TextField), findsNothing);
    },
  );

  testWidgets(
    'a tap on the name changes it; an empty name keeps the old one',
    (
      tester,
    ) async {
      await pumpRows(
        tester,
        categories: {
          'News': [0],
        },
      );
      await tester.tap(find.text('News'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'World');
      // A tap out of the field ends it too.
      await tester.tapAt(const Offset(180, 600));
      await tester.pumpAndSettle();
      expect(library(), startsWith('World: 0'));

      await tester.tap(find.text('World'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(library(), startsWith('World: 0'));
    },
  );

  testWidgets(
    'a long press on a name moves the category',
    (tester) async {
      await pumpRows(
        tester,
        categories: {
          'A': [0],
          'B': [1],
          'C': [2],
        },
      );
      await lift(
        tester,
        await drag(
          tester,
          find.text('C'),
          [
            tester.getCenter(find.text('A')) - const Offset(0, 4),
          ],
        ),
      );
      expect(
        library(),
        'C: 2 / A: 0 / B: 1 / null: 3 4 5',
      );

      // Never after the podcasts with no category.
      await lift(
        tester,
        await drag(
          tester,
          find.text('C'),
          [
            tester.getBottomLeft(tile(3)) + const Offset(20, -2),
          ],
        ),
      );
      expect(
        library(),
        'A: 0 / B: 1 / C: 2 / null: 3 4 5',
      );
    },
  );

  testWidgets(
    'a category on the zone goes away, after a question',
    (
      tester,
    ) async {
      await pumpRows(
        tester,
        categories: {
          'News': [0, 1],
        },
      );
      Future<void> toZone() async {
        final gesture = await drag(tester, find.text('News'), []);
        expect(find.text(_addZone), findsNothing);
        await gesture.moveTo(tester.getCenter(find.text(_deleteZone)));
        await tester.pump();
        await lift(tester, gesture);
        expect(
          find.text('Delete “News”?'),
          findsOneWidget,
        );
      }

      await toZone();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(library(), 'News: 0 1 / null: 2 3 4 5');

      await toZone();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(library(), 'null: 0 1 2 3 4 5');
    },
  );

  testWidgets(
    'a drop at its own place moves nothing',
    (tester) async {
      await pumpRows(tester);
      final gesture = await drag(tester, tile(1), []);
      await gesture.moveBy(const Offset(4, 4));
      await tester.pump();
      await lift(tester, gesture);
      expect(library(), 'null: 0 1 2 3 4 5');
    },
  );

  testWidgets(
    'new podcasts during a drag (a refresh): no move, no scroll',
    (
      tester,
    ) async {
      await pumpRows(tester, count: 12);
      final gesture = await drag(
        tester,
        tile(0),
        [tester.getCenter(tile(2))],
      );
      shown.value = _shows.take(11).toList();
      await tester.pump();
      // At the right edge, where a drag scrolls.
      await gesture.moveTo(tester.getCenter(tile(2)).translate(200, 0));
      await tester.pump(const Duration(milliseconds: 300));
      expect(_offsetOf(tester), 0);
      await lift(tester, gesture);

      expect(
        library(),
        'null: 0 1 2 3 4 5 6 7 8 9 10 11',
      );
      expect(find.text(_addZone), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'the tiles keep their places in the entrance during a drag',
    (
      tester,
    ) async {
      await pumpRows(
        tester,
        categories: {
          'News': [0, 1],
        },
        count: 4,
      );
      Map<Key?, int> places() {
        return {
          for (final entrance in tester.widgetList<Entrance>(find.byType(Entrance))) entrance.key: entrance.index,
        };
      }

      final before = places();
      expect(before.values.toSet(), {0, 1, 2, 3});

      final gesture = await drag(
        tester,
        tile(0),
        [
          tester.getCenter(tile(0)) + const Offset(0, 4),
          const Offset(-50, -50),
          tester.getCenter(tile(0)) + const Offset(0, 4),
        ],
      );
      expect(places(), before);
      await lift(tester, gesture);
    },
  );

  testWidgets(
    'a lifted tile at the edge scrolls its row',
    (tester) async {
      await pumpRows(tester, count: 12);
      final y = tester.getCenter(tile(0)).dy;
      final gesture = await drag(tester, tile(0), [Offset(340, y)]);
      await tester.pumpFor(
        const Duration(milliseconds: 2400),
        step: const Duration(milliseconds: 16),
      );
      expect(_offsetOf(tester), greaterThan(400));
      await lift(tester, gesture);
      expect(
        library(),
        'null: 1 2 3 4 5 6 7 8 9 10 11 0',
      );
    },
  );

  testWidgets(
    'on its side, the list scrolls to the categories under the zone',
    (tester) async {
      await pumpRows(
        tester,
        categories: {
          'A': [0],
          'B': [1],
          'C': [2],
          'D': [3],
        },
        count: 4,
        side: PlayerDock.sideWidth,
        size: const Size(800, 360),
      );
      final gesture = await drag(tester, tile(0), []);
      final zone = tester.getRect(
        find
            .ancestor(
              matching: find.byType(Material),
              of: find.text(_addZone),
            )
            .first,
      );
      await gesture.moveTo(
        Offset(
          tester.getCenter(tile(0)).dx,
          zone.top - 10,
        ),
      );
      await tester.pumpFor(
        const Duration(milliseconds: 1600),
        step: const Duration(milliseconds: 16),
      );
      await gesture.moveTo(tester.getCenter(find.text('D')));
      await tester.pump();
      await lift(tester, gesture);
      expect(library(), 'B: 1 / C: 2 / D: 3 0');
    },
  );

  group(
    'two lines for each category',
    () {
      testWidgets(
        'down, then to the right; they scroll together',
        (
          tester,
        ) async {
          await pumpRows(tester, lines: CategoryLines.two);
          expect(
            tester.getCenter(tile(1)).dx,
            tester.getCenter(tile(0)).dx,
          );
          expect(
            tester.getCenter(tile(1)).dy,
            greaterThan(tester.getCenter(tile(0)).dy),
          );
          expect(
            tester.getCenter(tile(2)).dy,
            tester.getCenter(tile(0)).dy,
          );
        },
      );

      testWidgets(
        'a drag finds the line under the finger',
        (tester) async {
          await pumpRows(tester, lines: CategoryLines.two);
          await lift(
            tester,
            await drag(
              tester,
              tile(0),
              [tester.getCenter(tile(3))],
            ),
          );
          expect(library(), 'null: 1 2 3 0 4 5');
        },
      );

      testWidgets(
        'one line when all fit, and the lines stay during a drag',
        (
          tester,
        ) async {
          await pumpRows(
            tester,
            categories: {
              'News': [0, 1, 2, 3],
            },
            count: 9,
            lines: CategoryLines.two,
          );
          expect(
            tester.getCenter(tile(1)).dy,
            tester.getCenter(tile(0)).dy,
          );
          final below = tester.getTopLeft(find.text('No category'));
          final gesture = await drag(
            tester,
            tile(4),
            [tester.getCenter(tile(1))],
          );
          expect(
            tester.getTopLeft(find.text('No category')),
            below,
          );
          await lift(tester, gesture);
          expect(
            library(),
            'News: 0 4 1 2 3 / null: 5 6 7 8',
          );
          // Five do not fit, four do.
          expect(
            tester.getTopLeft(find.text('No category')).dy,
            greaterThan(below.dy),
          );
          expect(
            tester.getCenter(tile(6)).dy,
            tester.getCenter(tile(5)).dy,
          );
        },
      );
    },
  );

  testWidgets(
    'the name has the episodes started and new of its podcasts',
    (
      tester,
    ) async {
      await pumpRows(
        tester,
        categories: {
          'News': [0, 1],
          'Quiet': [2],
        },
        counts: {
          _shows[0].feedUrl: const ListeningCounts(fresh: 2, started: 1, unplayed: 19),
          _shows[1].feedUrl: const ListeningCounts(fresh: 9, started: 1, unplayed: 14),
        },
      );
      await tester.pumpAndSettle();
      Finder inHeading(
        String name,
        Finder matching,
      ) {
        return find.descendant(
          matching: matching,
          of: find.widgetWithText(CategoryHeading, name),
        );
      }

      // The full number, not 9+: a category has more room than a tile.
      expect(
        inHeading('News', find.text('11')),
        findsOneWidget,
      );
      expect(
        inHeading('News', find.text('2')),
        findsOneWidget,
      );
      // The words are only for a screen reader.
      String spoken(Type mark) {
        return tester.getSemantics(inHeading('News', find.byType(mark))).label;
      }

      expect(spoken(NewBadge), contains('11 new'));
      expect(
        spoken(StartedCount),
        contains('2 in progress'),
      );
      // Nothing for zero.
      expect(
        inHeading('Quiet', find.byType(NewBadge)),
        findsNothing,
      );
      expect(
        inHeading('Quiet', find.byType(StartedCount)),
        findsNothing,
      );
    },
  );

  testWidgets(
    'a screen reader moves the podcasts and the categories',
    (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpRows(
        tester,
        categories: {
          'A': [0, 1],
          'B': [2],
        },
        count: 4,
      );

      List<String?> labels(SemanticsNode node) {
        return [
          for (final id in node.getSemanticsData().customSemanticsActionIds ?? const <int>[])
            CustomSemanticsAction.getAction(id)?.label,
        ];
      }

      SemanticsNode nodeOf(String label) {
        return find.semantics
            .byPredicate(
              (node) => labels(node).isNotEmpty && (node.label == label || node.getSemanticsData().tooltip == label),
            )
            .evaluate()
            .single;
      }

      Future<void> act({
        required String action,
        required String label,
      }) async {
        final node = nodeOf(label);
        final ids = node.getSemanticsData().customSemanticsActionIds ?? const [];
        tester.binding.performSemanticsAction(
          SemanticsActionEvent(
            arguments: ids[labels(node).indexOf(action)],
            nodeId: node.id,
            type: SemanticsAction.customAction,
            viewId: tester.view.viewId,
          ),
        );
        await tester.pumpAndSettle();
      }

      // The first has no left.
      expect(
        labels(nodeOf('Show 0')),
        isNot(contains('Move left')),
      );
      await act(action: 'Move right', label: 'Show 0');
      expect(library(), 'A: 1 0 / B: 2 / null: 3');
      await act(action: 'Move left', label: 'Show 0');
      await act(action: 'Move to “B”', label: 'Show 0');
      expect(library(), 'A: 1 / B: 2 0 / null: 3');
      await act(
        action: 'Move to “No category”',
        label: 'Show 0',
      );
      expect(library(), 'A: 1 / B: 2 / null: 3 0');

      expect(
        labels(nodeOf('A')),
        isNot(contains('Move up')),
      );
      await act(action: 'Move down', label: 'A');
      expect(library(), 'B: 2 / A: 1 / null: 3 0');
      await act(action: 'Move up', label: 'A');
      expect(library(), 'A: 1 / B: 2 / null: 3 0');
      await act(
        action: 'Delete the category',
        label: 'A',
      );
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(library(), 'B: 2 / null: 1 3 0');
      await act(
        action: 'Move to a new category',
        label: 'Show 3',
      );
      expect(
        library(),
        'B: 2 / New category: 3 / null: 1 0',
      );
      handle.dispose();
    },
  );
}

int _numberOf(FeedUrl url) {
  return _shows.indexWhere((podcast) => podcast.feedUrl == url);
}

double _offsetOf(WidgetTester tester) {
  return tester.widget<GridView>(find.byType(GridView)).controller?.offset ?? -1;
}

Podcast _show(int i) {
  return Podcast(
    feedUrl: FeedUrl(Uri.parse('https://example.com/$i.xml')),
    title: 'Show $i',
  );
}

/// Waits until every tile came in: a tile that waits for its turn is not
/// seen, and has no semantics. pumpAndSettle does not wait for its timer.
Future<void> _waitForEntrance(WidgetTester tester) async {
  await tester.pump(EntranceStagger.window);
  await tester.pumpAndSettle();
}
