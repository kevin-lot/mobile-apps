import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/providers/services.dart';
import 'package:podkast/src/ui/player/queue_screen.dart';
import 'package:podkast/src/ui/texts.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/text_link.dart';

import '../support/fakes.dart';

void main() {
  testWidgets(
    'each queued episode in its own podcast colours',
    (tester) async {
      PodcastEpisode item({
        required String show,
        required String title,
      }) {
        final podcast = Podcast(
          feedUrl: FeedUrl(
            Uri.parse(
              'https://example.com/$show.xml',
            ),
          ),
          title: show,
        );
        return PodcastEpisode(
          podcast,
          Episode(
            audioUrl: AudioUrl(
              Uri.parse(
                'https://example.com/$title.mp3',
              ),
            ),
            guid: EpisodeId(title),
            title: title,
          ),
        );
      }

      final playback = FakePlayback()
        ..nowPlaying.value = item(show: 'Alpha', title: 'Playing')
        ..upNext.value = [
          item(show: 'Alpha', title: 'A1'),
          item(show: 'Zebra Talk', title: 'Z1'),
          item(show: 'Alpha', title: 'A2'),
        ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [playbackProvider.overrideWithValue(playback)],
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(QueueScreen.route(context)),
                child: const Text('open'),
              ),
            ),
            localizationsDelegates: podkastTextsDelegates,
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      Color stripOf(String title) {
        final strip = tester.widget<DecoratedBox>(
          find.ancestor(
            matching: find.byKey(const ValueKey('podcast-strip')),
            of: find.text(title),
          ),
        );
        return ((strip.decoration as BoxDecoration).border as Border).left.color;
      }

      expect(stripOf('A1'), stripOf('A2'));
      expect(stripOf('A1'), isNot(stripOf('Z1')));
      // "Now playing" and the bar: the playing podcast's colours.
      expect(stripOf('Playing'), stripOf('A1'));
    },
  );

  testWidgets(
    'no title bar: "Clear" on the line of "Up next"',
    (tester) async {
      PodcastEpisode item(String title) {
        return PodcastEpisode(
          Podcast(
            feedUrl: FeedUrl(
              Uri.parse(
                'https://example.com/alpha.xml',
              ),
            ),
            title: 'Alpha',
          ),
          Episode(
            audioUrl: AudioUrl(
              Uri.parse(
                'https://example.com/$title.mp3',
              ),
            ),
            guid: EpisodeId(title),
            title: title,
          ),
        );
      }

      final playback = FakePlayback()
        ..nowPlaying.value = item('Playing')
        ..upNext.value = [item('A1')];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [playbackProvider.overrideWithValue(playback)],
          child: MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(QueueScreen.route(context)),
                child: const Text('open'),
              ),
            ),
            localizationsDelegates: podkastTextsDelegates,
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          matching: find.byType(AppBar),
          of: find.byType(QueueScreen),
        ),
        findsNothing,
      );
      final heading = tester.getRect(find.text('Up next'));
      final clear = tester.getRect(find.text('Clear'));
      expect(
        clear.center.dy,
        moreOrLessEquals(heading.center.dy, epsilon: 1),
      );
      expect(clear.left, greaterThan(heading.right));
      // The roles of the design system: section titles, and a link in the violet of the app.
      for (final title in ['Now playing', 'Up next']) {
        expect(
          find.widgetWithText(SectionHeading, title),
          findsOneWidget,
        );
      }
      expect(
        tester.widget<TextLink>(find.widgetWithText(TextLink, 'Clear')),
        isA<TextLink>().having((link) => link.brand, 'brand', true),
      );
    },
  );

  group(
    'rows that fold and unfold',
    () {
      PodcastEpisode item(String title) {
        return PodcastEpisode(
          Podcast(
            feedUrl: FeedUrl(
              Uri.parse(
                'https://example.com/alpha.xml',
              ),
            ),
            title: 'Alpha',
          ),
          Episode(
            audioUrl: AudioUrl(
              Uri.parse(
                'https://example.com/$title.mp3',
              ),
            ),
            guid: EpisodeId(title),
            title: title,
          ),
        );
      }

      Future<FakePlayback> open(
        WidgetTester tester, {
        bool reduceMotion = false,
      }) async {
        final playback = FakePlayback()
          ..nowPlaying.value = item('Playing')
          ..upNext.value = [item('A1'), item('A2')];
        await tester.pumpWidget(
          ProviderScope(
            overrides: [playbackProvider.overrideWithValue(playback)],
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
                child: child ?? const SizedBox(),
              ),
              home: Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push(QueueScreen.route(context)),
                  child: const Text('open'),
                ),
              ),
              localizationsDelegates: podkastTextsDelegates,
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        return playback;
      }

      /// Swipes the row of [title] off the screen: its fold starts.
      Future<void> swipeAway(
        WidgetTester tester,
        String title,
      ) async {
        await tester.drag(find.text(title), const Offset(-700, 0));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
      }

      /// How far the row of [title] is unfolded, 0 to 1.
      double unfoldedOf(
        WidgetTester tester,
        String title,
      ) {
        return tester
            .widget<SizeTransition>(
              find
                  .ancestor(
                    matching: find.byType(SizeTransition),
                    of: find.text(title),
                  )
                  .first,
            )
            .sizeFactor
            .value;
      }

      testWidgets(
        'the first rows are there; an added one unfolds',
        (
          tester,
        ) async {
          final playback = await open(tester);
          expect(unfoldedOf(tester, 'A1'), 1);

          playback.upNext.value = [...playback.upNext.value, item('New')];
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(
            unfoldedOf(tester, 'New'),
            inExclusiveRange(0, 1),
          );

          await tester.pumpAndSettle();
          expect(unfoldedOf(tester, 'New'), 1);
        },
      );

      testWidgets(
        'a removed row folds away, then leaves the queue',
        (
          tester,
        ) async {
          final playback = await open(tester);
          await swipeAway(tester, 'A1');
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(
            unfoldedOf(tester, 'A1'),
            inExclusiveRange(0, 1),
          );
          expect(
            playback.calls,
            isNot(contains('removeFromQueue 0')),
          );

          await tester.pumpAndSettle();
          expect(
            playback.calls,
            contains('removeFromQueue 0'),
          );
          expect(find.text('A1'), findsNothing);
        },
      );

      testWidgets(
        '"Clear" empties the queue',
        (tester) async {
          final playback = await open(tester);
          await tester.tap(find.text('Clear'));
          await tester.pumpAndSettle();
          expect(playback.calls, ['clearQueue']);
          expect(
            find.textContaining('Nothing queued'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'the last row leaves: "Now playing" stays, with the help',
        (
          tester,
        ) async {
          final playback = await open(tester);
          final heading = tester.getRect(find.text('Up next'));
          final clear = find.text('Clear').hitTestable();
          expect(clear, findsOneWidget);
          expect(
            find.textContaining('Nothing queued'),
            findsNothing,
          );

          for (final title in ['A1', 'A2']) {
            await swipeAway(tester, title);
            await tester.pumpAndSettle();
          }
          expect(playback.upNext.value, isEmpty);
          expect(find.text('Now playing'), findsOneWidget);
          expect(find.text('Playing'), findsOneWidget);
          expect(
            tester.getRect(find.text('Up next')),
            heading,
          );
          expect(clear, findsNothing);
          // The rows have no handle: the text tells how to move one.
          expect(
            find.textContaining('touch and hold an episode'),
            findsOneWidget,
          );
          final help = tester.getRect(find.textContaining('Nothing queued'));
          expect(help.top, greaterThan(heading.bottom));

          playback.upNext.value = [item('New')];
          await tester.pumpAndSettle();
          expect(find.text('New'), findsOneWidget);
          expect(
            find.textContaining('Nothing queued'),
            findsNothing,
          );
          expect(clear, findsOneWidget);
        },
      );

      testWidgets(
        'a row has no button',
        (tester) async {
          await open(tester);
          expect(find.byType(IconButton), findsNothing);
          expect(
            find.byIcon(Icons.drag_handle),
            findsNothing,
          );
        },
      );

      for (final (side, dx) in [('left', -1.0), ('right', 1.0)]) {
        for (final (place, size) in [
          ('portrait', const Size(400, 800)),
          ('landscape', const Size(800, 400)),
        ]) {
          testWidgets(
            'a swipe to the $side removes the row ($place)',
            (
              tester,
            ) async {
              tester.view
                ..devicePixelRatio = 1
                ..physicalSize = size;
              addTearDown(tester.view.reset);
              final playback = await open(tester);
              final row = find.text('A2');

              // Too short: the row comes back.
              await tester.timedDrag(
                row,
                Offset(dx * size.width * 0.2, 0),
                Durations.long4,
              );
              await tester.pumpAndSettle();
              expect(playback.calls, isEmpty);
              expect(row, findsOneWidget);

              await tester.timedDrag(
                row,
                Offset(dx * size.width * 0.6, 0),
                Durations.long4,
              );
              await tester.pumpAndSettle();
              expect(playback.calls, ['removeFromQueue 1']);
              expect(row, findsNothing);
              expect(find.text('A1'), findsOneWidget);
              // The sheet from the left closes on a swipe, but not on a row.
              expect(find.byType(QueueScreen), findsOneWidget);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }

      testWidgets(
        'the page closes while a row folds: it is still removed',
        (
          tester,
        ) async {
          final playback = await open(tester);
          await swipeAway(tester, 'A1');
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(playback.calls, isEmpty);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          expect(playback.calls, ['removeFromQueue 0']);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'without animations, a removed row leaves at once',
        (
          tester,
        ) async {
          final playback = await open(tester, reduceMotion: true);
          await swipeAway(tester, 'A1');
          await tester.pump();
          await tester.pump();
          expect(
            playback.calls,
            contains('removeFromQueue 0'),
          );
        },
      );
    },
  );
}
