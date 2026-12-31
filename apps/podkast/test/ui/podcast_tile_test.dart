import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/library/cover_seeds.dart';
import 'package:podkast/src/library/podcast_stats.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/sleep_timer.dart';
import 'package:podkast/src/providers/feeds.dart';
import 'package:podkast/src/providers/services.dart';
import 'package:podkast/src/ui/artwork.dart';
import 'package:podkast/src/ui/podcast_colors.dart';
import 'package:podkast/src/ui/podcast_tile.dart';
import 'package:podkast/src/ui/podcast_tile_marks.dart';
import 'package:podkast/src/ui/texts.dart';

import '../support/fake_artworks.dart';
import '../support/fakes.dart';

void main() {
  testWidgets(
    'marks the podcast in the player, playing or paused',
    (
      tester,
    ) async {
      final playback = FakePlayback();
      final other = Podcast(
        feedUrl: FeedUrl(
          Uri.parse(
            'https://example.com/other.xml',
          ),
        ),
        title: 'Other',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            casterProvider.overrideWithValue(NoCaster()),
            playbackProvider.overrideWithValue(playback),
            sleepTimerProvider.overrideWithValue(SleepTimer()),
            listeningCountsProvider.overrideWith((_) => Stream.value({})),
          ],
          child: MaterialApp(
            home: Scaffold(body: _tiles([dartPodcast, other])),
            localizationsDelegates: podkastTextsDelegates,
          ),
        ),
      );
      final mark = find.byKey(const ValueKey('now-playing-mark'));
      double opacityOf(int i) {
        return tester.widget<AnimatedOpacity>(mark.at(i)).opacity;
      }

      expect([opacityOf(0), opacityOf(1)], [0, 0]);

      playback.nowPlaying.value = PodcastEpisode(dartPodcast, nullSafetyEpisode);
      playback.status.value = playback.status.value.copyWith(playing: true);
      // Not pumpAndSettle: the bars move as long as it plays.
      await tester.pump(const Duration(seconds: 1));
      expect([opacityOf(0), opacityOf(1)], [1, 0]);
      EqualizerBars barsOfFirst() {
        return tester.widget<EqualizerBars>(
          find.descendant(
            matching: find.byType(EqualizerBars),
            of: mark.at(0),
          ),
        );
      }

      expect(barsOfFirst().playing, isTrue);
      expect(tester.hasRunningAnimations, isTrue);
      // The mark has no label before the first step of its fade.
      await tester.pump(const Duration(seconds: 1));
      expect(
        _spoken(tester, dartPodcast),
        contains('now playing'),
      );
      expect(
        _spoken(tester, other),
        isNot(contains('now playing')),
      );
      expect(
        find.byTooltip('Dart Weekly'),
        findsOneWidget,
      );

      // In pause, the bars stay still.
      playback.status.value = playback.status.value.copyWith(playing: false);
      await tester.pumpAndSettle();
      expect(barsOfFirst().playing, isFalse);
      expect(tester.hasRunningAnimations, isFalse);
    },
  );

  testWidgets(
    'counts started and unplayed episodes under the tile',
    (
      tester,
    ) async {
      final other = Podcast(
        feedUrl: FeedUrl(
          Uri.parse(
            'https://example.com/other.xml',
          ),
        ),
        title: 'Other',
      );
      final never = Podcast(
        feedUrl: FeedUrl(
          Uri.parse(
            'https://example.com/never.xml',
          ),
        ),
        title: 'Never read',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            playbackProvider.overrideWithValue(FakePlayback()),
            listeningCountsProvider.overrideWith(
              (_) => Stream.value({
                dartPodcast.feedUrl: ListeningCounts(fresh: 3, started: 2, unplayed: 37),
                other.feedUrl: ListeningCounts(fresh: 0, started: 0, unplayed: 0),
              }),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: _tiles(
                [dartPodcast, other, never],
              ),
            ),
            localizationsDelegates: podkastTextsDelegates,
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey('tile-counts')),
        findsNWidgets(2),
      );
      expect(find.text('2'), findsOneWidget);
      // 9+ from 10: only a screen reader says the number.
      expect(find.text('9+'), findsOneWidget);
      expect(
        find.byIcon(Icons.timelapse),
        findsOneWidget,
      );
      expect(
        find.byIcon(Icons.library_music),
        findsOneWidget,
      );
      expect(
        find.byIcon(Icons.done_all),
        findsOneWidget,
      );
      expect(
        _spoken(tester, dartPodcast),
        allOf(
          contains('3 new'),
          contains('2 in progress'),
          contains('37 unplayed'),
        ),
      );
      expect(
        _spoken(tester, other),
        contains('0 unplayed'),
      );
      expect(
        find.byTooltip('Dart Weekly'),
        findsOneWidget,
      );
      // New episodes: a badge on the artwork's corner, only where there are.
      expect(
        find.byKey(const ValueKey('new-badge')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          matching: find.text('3'),
          of: find.byKey(const ValueKey('new-badge')),
        ),
        findsOneWidget,
      );
      expect(
        find.byTooltip('Never read'),
        findsOneWidget,
      );
      // Below the artwork, not over it.
      final art = find.byType(Artwork).first;
      expect(
        tester.getTopLeft(find.text('9+')).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(art).dy),
      );
    },
  );

  testWidgets(
    'a podcast of the phone folder has a folder mark',
    (
      tester,
    ) async {
      final local = Podcast(
        feedUrl: FeedUrl(
          Uri.file(
            '/storage/emulated/0/Podcasts/Archive Talk',
          ),
        ),
        title: 'Archive Talk',
      );
      final online = Podcast(
        feedUrl: FeedUrl(
          Uri.parse(
            'https://example.com/online.xml',
          ),
        ),
        title: 'Online',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            playbackProvider.overrideWithValue(FakePlayback()),
            listeningCountsProvider.overrideWith((_) => Stream.value({})),
          ],
          child: MaterialApp(
            home: Scaffold(body: _tiles([local, online])),
            localizationsDelegates: podkastTextsDelegates,
          ),
        ),
      );
      await tester.pump();

      final mark = find.byKey(const ValueKey('local-mark'));
      expect(mark, findsOneWidget);
      expect(
        find.descendant(
          matching: mark,
          of: find.byTooltip('Archive Talk'),
        ),
        findsOneWidget,
      );
      expect(
        _spoken(tester, local),
        contains('on this phone'),
      );
      expect(
        _spoken(tester, online),
        isNot(contains('on this phone')),
      );
      // On the artwork's top left: the new badge has the top right.
      final art = tester.getRect(find.byType(Artwork).first);
      expect(
        tester.getTopLeft(mark),
        art.topLeft + const Offset(6, 6),
      );
    },
  );

  testWidgets(
    'the marks take the cover colour',
    (tester) async {
      final cover = ArtworkUrl(
        Uri.parse(
          'https://example.com/cover.png',
        ),
      );
      final podcast = Podcast(
        artworkUrl: cover,
        feedUrl: FeedUrl(
          Uri.parse(
            'https://example.com/coloured.xml',
          ),
        ),
        title: 'Coloured',
      );
      final scheme = ColorScheme.fromSeed(
        dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
        seedColor: Colors.orange,
      );
      final first = CoverRevision(artworkUrl: cover, revision: 0);
      final playback = FakePlayback()..nowPlaying.value = PodcastEpisode(podcast, nullSafetyEpisode);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            artworksProvider.overrideWithValue(FakeArtworks()),
            casterProvider.overrideWithValue(NoCaster()),
            playbackProvider.overrideWithValue(playback),
            sleepTimerProvider.overrideWithValue(SleepTimer()),
            listeningCountsProvider.overrideWith(
              (_) => Stream.value({
                podcast.feedUrl: ListeningCounts(fresh: 0, started: 1, unplayed: 3),
              }),
            ),
            coverSeedProvider(first).overrideWith((_) async => CoverSeed(Colors.orange.toARGB32())),
          ],
          child: MaterialApp(
            home: Scaffold(body: _tiles([podcast])),
            localizationsDelegates: podkastTextsDelegates,
          ),
        ),
      );
      await tester.pumpAndSettle();

      Color? iconColor(IconData icon) {
        return tester.widget<Icon>(find.byIcon(icon)).color;
      }

      expect(
        iconColor(Icons.timelapse),
        scheme.primary,
      );
      expect(
        iconColor(Icons.library_music),
        isNot(scheme.primary),
      );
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
        contains(
          BorderRadius.circular(
            Artwork.radiusOf(size),
          ),
        ),
      );
    },
  );

  group(
    'the counts on a tile: 9+ from 10',
    () {
      Future<void> pump(
        WidgetTester tester,
        Widget mark,
      ) {
        return tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: Center(child: mark)),
            localizationsDelegates: podkastTextsDelegates,
          ),
        );
      }

      final colors = ColorScheme.fromSeed(seedColor: Colors.purple);

      for (final (count, shown) in [(9, '9'), (10, '9+')]) {
        testWidgets(
          'new episodes: $count shows $shown',
          (tester) async {
            await pump(
              tester,
              NewBadge(colors: colors, count: count),
            );
            expect(find.text(shown), findsOneWidget);
          },
        );

        testWidgets(
          'started and unplayed: $count shows $shown',
          (tester) async {
            await pump(
              tester,
              TileCounts(
                colors: colors,
                counts: ListeningCounts(
                  fresh: 0,
                  started: count,
                  unplayed: count,
                ),
              ),
            );
            expect(find.text(shown), findsNWidgets(2));
          },
        );
      }
    },
  );
}

/// What a screen reader says on the tile of [podcast], besides its tooltip.
String _spoken(
  WidgetTester tester,
  Podcast podcast,
) {
  return tester
      .getSemantics(
        find.descendant(
          matching: find.byType(InkWell),
          of: find.byTooltip(podcast.title),
        ),
      )
      .label;
}

Widget _tiles(List<Podcast> podcasts) {
  return Wrap(
    children: [
      for (final podcast in podcasts)
        SizedBox(
          width: 75,
          child: PodcastTile(onTap: () {}, podcast: podcast, size: 75),
        ),
    ],
  );
}
