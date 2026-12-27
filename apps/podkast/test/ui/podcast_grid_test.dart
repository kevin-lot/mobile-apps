import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/library/cover_seeds.dart';
import 'package:podkast/src/library/podcast_stats.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/providers/feeds.dart';
import 'package:podkast/src/providers/services.dart';
import 'package:podkast/src/ui/artwork.dart';
import 'package:podkast/src/ui/layout.dart';
import 'package:podkast/src/ui/motion.dart';
import 'package:podkast/src/ui/podcast_colors.dart';
import 'package:podkast/src/ui/podcast_grid.dart';
import 'package:podkast/src/ui/podcast_tile_marks.dart';
import 'package:podkast/src/ui/texts.dart';

import '../support/fake_artworks.dart';
import '../support/fakes.dart';

/// A tile that goes to another place.
extension type const _Move._(({int from, int to}) _value) {
  const _Move({required int from, required int to})
    : this._((from: from, to: to));

  int get from => _value.from;

  int get to => _value.to;
}

void main() {
  final shows = [
    for (var i = 0; i < 6; i++)
      Podcast(
        feedUrl: FeedUrl(Uri.parse('https://example.com/$i.xml')),
        title: 'Show $i',
      ),
  ];

  /// A grid of [shows] on a phone (4 a row), that records the moves.
  Future<List<_Move>> pumpMovable(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final moves = <_Move>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playbackProvider.overrideWithValue(FakePlayback()),
          listeningCountsProvider.overrideWith((_) => Stream.value({})),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: PodcastGrid(
              onMove: (from, to) => moves.add(_Move(from: from, to: to)),
              tiles: [
                for (final podcast in shows)
                  PodcastTileData(onTap: () {}, podcast: podcast),
              ],
            ),
          ),
          localizationsDelegates: podkastTextsDelegates,
        ),
      ),
    );
    await waitForEntrance(tester);
    return moves;
  }

  Finder tile(int i) => find.byKey(ValueKey(shows[i].feedUrl));

  testWidgets('a long press lifts a tile and shows its title; a drag puts it '
      'at its new place', (tester) async {
    final moves = await pumpMovable(tester);
    final third = tester.getCenter(tile(2));

    final gesture = await tester.startGesture(tester.getCenter(tile(0)));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    // The tooltip shows the title, as a long press did before.
    expect(
      find.descendant(
        matching: find.text('Show 0'),
        of: find.byWidgetPredicate(
          (widget) => widget.runtimeType.toString() == '_TooltipBox',
        ),
      ),
      findsOneWidget,
    );
    final start = tester.getCenter(tile(0));
    for (var step = 1; step <= 4; step++) {
      await gesture.moveTo(start + (third - start) * (step / 4));
      await tester.pump();
    }
    // The others shift while the tile moves: Show 1 is now first.
    expect(tester.getCenter(tile(1)).dx, lessThan(third.dx));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(moves, [const _Move(from: 0, to: 2)]);
  });

  testWidgets('new tiles during a drag (a refresh): no move, no error', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final moves = <_Move>[];
    final shown = ValueNotifier(shows);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playbackProvider.overrideWithValue(FakePlayback()),
          listeningCountsProvider.overrideWith((_) => Stream.value({})),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder(
              builder: (context, podcasts, _) => PodcastGrid(
                onMove: (from, to) => moves.add(_Move(from: from, to: to)),
                tiles: [
                  for (final podcast in podcasts)
                    PodcastTileData(onTap: () {}, podcast: podcast),
                ],
              ),
              valueListenable: shown,
            ),
          ),
          localizationsDelegates: podkastTextsDelegates,
        ),
      ),
    );
    await waitForEntrance(tester);
    final last = tester.getCenter(tile(5));

    final gesture = await tester.startGesture(tester.getCenter(tile(0)));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    await gesture.moveTo(last);
    await tester.pump();
    shown.value = shows.take(2).toList();
    await tester.pump();
    await gesture.moveBy(const Offset(4, 4));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(moves, isEmpty);
  });

  testWidgets('a drag that new tiles cancelled does not scroll the grid', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final many = [
      for (var i = 0; i < 60; i++)
        Podcast(
          feedUrl: FeedUrl(Uri.parse('https://example.com/m$i.xml')),
          title: 'M$i',
        ),
    ];
    final shown = ValueNotifier(many);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playbackProvider.overrideWithValue(FakePlayback()),
          listeningCountsProvider.overrideWith((_) => Stream.value({})),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder(
              builder: (context, podcasts, _) => PodcastGrid(
                onMove: (_, _) {},
                tiles: [
                  for (final podcast in podcasts)
                    PodcastTileData(onTap: () {}, podcast: podcast),
                ],
              ),
              valueListenable: shown,
            ),
          ),
          localizationsDelegates: podkastTextsDelegates,
        ),
      ),
    );
    await waitForEntrance(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(ValueKey(many.first.feedUrl))),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    shown.value = many.skip(1).toList();
    await tester.pump();
    // At the bottom edge, where a drag scrolls.
    await gesture.moveTo(const Offset(180, 790));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final offset = tester
        .widget<GridView>(find.byType(GridView))
        .controller
        ?.offset;
    await gesture.up();
    await tester.pumpAndSettle();

    expect(offset, 0);
  });

  testWidgets('a drop at its own place moves nothing', (tester) async {
    final moves = await pumpMovable(tester);

    final gesture = await tester.startGesture(tester.getCenter(tile(1)));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    await gesture.moveBy(const Offset(4, 4));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(moves, isEmpty);
  });

  testWidgets('a screen reader moves a tile left or right', (tester) async {
    final handle = tester.ensureSemantics();
    final moves = await pumpMovable(tester);

    SemanticsNode nodeOf(int i) =>
        find.semantics.byLabel('Show $i').evaluate().single;

    void act(int i, String label) {
      final node = nodeOf(i);
      final id = node.getSemanticsData().customSemanticsActionIds?.firstWhere(
        (action) => CustomSemanticsAction.getAction(action)?.label == label,
      );
      tester.binding.performSemanticsAction(
        SemanticsActionEvent(
          arguments: id,
          nodeId: node.id,
          type: SemanticsAction.customAction,
          viewId: tester.view.viewId,
        ),
      );
    }

    act(1, 'Move left');
    act(1, 'Move right');
    expect(moves, const [_Move(from: 1, to: 0), _Move(from: 1, to: 2)]);
    // The first has no left, the last no right.
    String labels(int i) => [
      for (final id
          in tester
                  .getSemantics(tile(i))
                  .getSemanticsData()
                  .customSemanticsActionIds ??
              const <int>[])
        CustomSemanticsAction.getAction(id)?.label,
    ].join(', ');
    expect(labels(0), 'Move right');
    expect(labels(5), 'Move left');
    handle.dispose();
  });

  /// The columns of the grid on a [width] × [height] screen, beside a player of
  /// [side].
  Future<int> columnsOn(
    WidgetTester tester,
    double width,
    double height, {
    double side = 0,
  }) async {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tiles = [
      for (var i = 0; i < 12; i++)
        PodcastTileData(
          onTap: () {},
          podcast: Podcast(
            feedUrl: FeedUrl(Uri.parse('https://example.com/$i.xml')),
            title: 'Show $i',
          ),
        ),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playbackProvider.overrideWithValue(FakePlayback()),
          listeningCountsProvider.overrideWith((_) => Stream.value({})),
        ],
        child: MaterialApp(
          home: Padding(
            padding: EdgeInsets.only(left: side),
            child: Scaffold(body: PodcastGrid(tiles: tiles)),
          ),
          localizationsDelegates: podkastTextsDelegates,
        ),
      ),
    );
    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    return delegate.crossAxisCount;
  }

  testWidgets('a phone: 4 per row in portrait', (tester) async {
    expect(await columnsOn(tester, 360, 800), 4);
  });

  testWidgets('a phone: 5 per row in landscape, beside the side player', (
    tester,
  ) async {
    expect(await columnsOn(tester, 800, 360, side: PlayerDock.sideWidth), 5);
  });

  testWidgets('more on a wide window', (tester) async {
    expect(await columnsOn(tester, 1200, 800), 10);
  });

  testWidgets('at most 10 per row', (tester) async {
    expect(await columnsOn(tester, 2000, 800), 10);
  });

  testWidgets('marks the podcast in the player, playing or paused', (
    tester,
  ) async {
    final playback = FakePlayback();
    final other = Podcast(
      feedUrl: FeedUrl(Uri.parse('https://example.com/other.xml')),
      title: 'Other',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          casterProvider.overrideWithValue(NoCaster()),
          playbackProvider.overrideWithValue(playback),
          listeningCountsProvider.overrideWith((_) => Stream.value({})),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: PodcastGrid(
              tiles: [
                for (final podcast in [dartPodcast, other])
                  PodcastTileData(onTap: () {}, podcast: podcast),
              ],
            ),
          ),
          localizationsDelegates: podkastTextsDelegates,
        ),
      ),
    );
    final mark = find.byKey(const ValueKey('now-playing-mark'));
    double opacityOf(int i) =>
        tester.widget<AnimatedOpacity>(mark.at(i)).opacity;
    expect([opacityOf(0), opacityOf(1)], [0, 0]);

    playback.nowPlaying.value = PodcastEpisode(dartPodcast, nullSafetyEpisode);
    playback.status.value = playback.status.value.copyWith(playing: true);
    // Not pumpAndSettle: the bars move as long as it plays.
    await tester.pump(const Duration(seconds: 1));
    expect([opacityOf(0), opacityOf(1)], [1, 0]);
    EqualizerBars barsOfFirst() => tester.widget<EqualizerBars>(
      find.descendant(matching: find.byType(EqualizerBars), of: mark.at(0)),
    );
    expect(barsOfFirst().playing, isTrue);
    expect(tester.hasRunningAnimations, isTrue);
    expect(find.byTooltip('Dart Weekly · now playing'), findsOneWidget);

    // In pause, the bars stay still.
    playback.status.value = playback.status.value.copyWith(playing: false);
    await tester.pumpAndSettle();
    expect(barsOfFirst().playing, isFalse);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('counts started and unplayed episodes under the tile', (
    tester,
  ) async {
    final other = Podcast(
      feedUrl: FeedUrl(Uri.parse('https://example.com/other.xml')),
      title: 'Other',
    );
    final never = Podcast(
      feedUrl: FeedUrl(Uri.parse('https://example.com/never.xml')),
      title: 'Never read',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playbackProvider.overrideWithValue(FakePlayback()),
          listeningCountsProvider.overrideWith(
            (_) => Stream.value({
              dartPodcast.feedUrl: ListeningCounts(
                fresh: 3,
                started: 2,
                unplayed: 37,
              ),
              other.feedUrl: ListeningCounts(fresh: 0, started: 0, unplayed: 0),
            }),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: PodcastGrid(
              tiles: [
                for (final podcast in [dartPodcast, other, never])
                  PodcastTileData(onTap: () {}, podcast: podcast),
              ],
            ),
          ),
          localizationsDelegates: podkastTextsDelegates,
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('tile-counts')), findsNWidgets(2));
    expect(find.text('2'), findsOneWidget);
    // 9+ from 10: the tooltip has the number.
    expect(find.text('9+'), findsOneWidget);
    expect(find.byIcon(Icons.timelapse), findsOneWidget);
    expect(find.byIcon(Icons.library_music), findsOneWidget);
    expect(find.byIcon(Icons.done_all), findsOneWidget);
    expect(
      find.byTooltip('Dart Weekly · 3 new · 2 in progress · 37 unplayed'),
      findsOneWidget,
    );
    // New episodes: a badge on the artwork's corner, only where there are.
    expect(find.byKey(const ValueKey('new-badge')), findsOneWidget);
    expect(
      find.descendant(
        matching: find.text('3'),
        of: find.byKey(const ValueKey('new-badge')),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Never read'), findsOneWidget);
    // Below the artwork, not over it.
    final art = find.byType(Artwork).first;
    expect(
      tester.getTopLeft(find.text('9+')).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(art).dy),
    );
  });

  testWidgets('a podcast of the phone folder has a folder mark', (
    tester,
  ) async {
    final local = Podcast(
      feedUrl: FeedUrl(Uri.file('/storage/emulated/0/Podcasts/Archive Talk')),
      title: 'Archive Talk',
    );
    final online = Podcast(
      feedUrl: FeedUrl(Uri.parse('https://example.com/online.xml')),
      title: 'Online',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playbackProvider.overrideWithValue(FakePlayback()),
          listeningCountsProvider.overrideWith((_) => Stream.value({})),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: PodcastGrid(
              tiles: [
                for (final podcast in [local, online])
                  PodcastTileData(onTap: () {}, podcast: podcast),
              ],
            ),
          ),
          localizationsDelegates: podkastTextsDelegates,
        ),
      ),
    );
    await tester.pump();

    final mark = find.byKey(const ValueKey('local-mark'));
    expect(mark, findsOneWidget);
    // TalkBack says it once, from the tooltip: the icon has no label.
    final icon = tester.widget<Icon>(
      find.descendant(matching: find.byType(Icon), of: mark),
    );
    expect(icon.semanticLabel, isNull);
    expect(
      find.descendant(
        matching: mark,
        of: find.byTooltip('Archive Talk · on this phone'),
      ),
      findsOneWidget,
    );
    // On the artwork's top left: the new badge has the top right.
    final art = tester.getRect(find.byType(Artwork).first);
    expect(tester.getTopLeft(mark), art.topLeft + const Offset(6, 6));
  });

  testWidgets('the marks take the cover colour', (tester) async {
    final cover = ArtworkUrl(Uri.parse('https://example.com/cover.png'));
    final podcast = Podcast(
      artworkUrl: cover,
      feedUrl: FeedUrl(Uri.parse('https://example.com/coloured.xml')),
      title: 'Coloured',
    );
    final scheme = ColorScheme.fromSeed(
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      seedColor: Colors.orange,
    );
    final first = CoverRevision(artworkUrl: cover, revision: 0);
    final playback = FakePlayback()
      ..nowPlaying.value = PodcastEpisode(podcast, nullSafetyEpisode);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          artworksProvider.overrideWithValue(FakeArtworks()),
          casterProvider.overrideWithValue(NoCaster()),
          playbackProvider.overrideWithValue(playback),
          listeningCountsProvider.overrideWith(
            (_) => Stream.value({
              podcast.feedUrl: ListeningCounts(
                fresh: 0,
                started: 1,
                unplayed: 3,
              ),
            }),
          ),
          coverSeedProvider(first)
              .overrideWith((_) async => CoverSeed(Colors.orange.toARGB32())),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: PodcastGrid(
              tiles: [PodcastTileData(onTap: () {}, podcast: podcast)],
            ),
          ),
          localizationsDelegates: podkastTextsDelegates,
        ),
      ),
    );
    await tester.pumpAndSettle();

    Color? iconColor(IconData icon) =>
        tester.widget<Icon>(find.byIcon(icon)).color;
    expect(iconColor(Icons.timelapse), scheme.primary);
    expect(iconColor(Icons.library_music), isNot(scheme.primary));
    // The now-playing badge (paused) and ring.
    expect(
      tester.widget<EqualizerBars>(find.byType(EqualizerBars)).color,
      scheme.onPrimary,
    );
    final ring = tester.widgetList<DecoratedBox>(
      find.descendant(
        matching: find.byType(DecoratedBox),
        of: find.byKey(const ValueKey('now-playing-mark')),
      ),
    );
    expect(
      ring.map((box) => (box.decoration as BoxDecoration).border?.top.color),
      contains(scheme.primary),
    );
    // The ring follows the artwork's corners.
    final size = tester.widget<Artwork>(find.byType(Artwork)).size;
    expect(
      ring.map((box) => (box.decoration as BoxDecoration).borderRadius),
      contains(BorderRadius.circular(Artwork.radiusOf(size))),
    );
  });

  group('the counts on a tile: 9+ from 10', () {
    Future<void> pump(WidgetTester tester, Widget mark) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Center(child: mark)),
        localizationsDelegates: podkastTextsDelegates,
      ),
    );

    final colors = ColorScheme.fromSeed(seedColor: Colors.purple);

    for (final (count, shown) in [(9, '9'), (10, '9+')]) {
      testWidgets('new episodes: $count shows $shown', (tester) async {
        await pump(tester, NewBadge(colors: colors, count: count));
        expect(find.text(shown), findsOneWidget);
      });

      testWidgets('started and unplayed: $count shows $shown', (tester) async {
        await pump(
          tester,
          TileCounts(
            colors: colors,
            counts: ListeningCounts(fresh: 0, started: count, unplayed: count),
          ),
        );
        expect(find.text(shown), findsNWidgets(2));
      });
    }
  });
}

/// Waits until every tile came in: a tile that waits for its turn is not
/// seen, and has no semantics. pumpAndSettle does not wait for its timer.
Future<void> waitForEntrance(WidgetTester tester) async {
  await tester.pump(EntranceStagger.window);
  await tester.pumpAndSettle();
}
