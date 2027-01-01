/// The texts of the players never overlap, on a phone and on a tablet.
library;

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/models/chapter.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/ui/player/mini_player.dart';
import 'package:podkast/src/ui/player/player_screen.dart';
import 'package:podkast/src/ui/player/seek_bar.dart';
import 'package:podkast/src/ui/player/side_player.dart';
import 'package:podkast/src/ui/progress_outline.dart';
import 'package:shared_testing/roboto.dart';

import '../support/app_harness.dart';
import '../support/episode_on_screen.dart';
import '../support/fakes.dart';

/// A [text] and its [place] on the screen.
extension type const _ShownText._(({Rect place, String text}) _value) {
  const _ShownText({
    required Rect place,
    required String text,
  }) : this._((place: place, text: text));

  Rect get place {
    return _value.place;
  }

  String get text {
    return _value.text;
  }
}

/// The theme's line height of a label, 1.43 × 14 sp, is 20.02 px: the text
/// takes 20 px.
const _subPixel = 0.1;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(loadRoboto);

  /// The texts drawn under [of].
  List<_ShownText> textsIn(
    WidgetTester tester,
    Finder of,
  ) {
    return [
      for (final element in find.descendant(matching: find.byType(RichText), of: of).evaluate())
        // Not an icon: Flutter draws one as a text.
        if (element.findAncestorWidgetOfExactType<Icon>() == null)
          if (element.renderObject case final RenderParagraph paragraph
              when paragraph.hasSize && paragraph.size.width > 0)
            _ShownText(
              place: MatrixUtils.transformRect(
                paragraph.getTransformTo(null),
                Offset.zero & paragraph.size,
              ),
              text: paragraph.text.toPlainText(),
            ),
    ];
  }

  /// The pairs of texts under [of] that overlap.
  List<String> overlaps(
    WidgetTester tester,
    Finder of,
  ) {
    final texts = textsIn(tester, of);
    return [
      for (var i = 0; i < texts.length; i++)
        for (var j = i + 1; j < texts.length; j++)
          if (texts[i].place.overlaps(texts[j].place))
            '"${texts[i].text}" ${texts[i].place} and '
                '"${texts[j].text}" ${texts[j].place}',
    ];
  }

  testWidgets(
    'the full player: the same space above the artwork, under '
    'it and at the bottom',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester);
      await openDartWeekly(tester);
      await tester.episode('Null safety deep dive').tap();
      await tester.episode('Null safety deep dive').openPlayer();

      final player = find.byType(PlayerScreen);
      Rect rectOf(Finder finder) {
        return tester.getRect(find.descendant(matching: finder, of: player).first);
      }

      // The outline is the edge of the artwork that the eye sees.
      final artwork = rectOf(find.byType(ProgressOutline));
      final title = rectOf(find.text('Null safety deep dive'));
      final lastRow = rectOf(find.byTooltip('Playback speed'));

      final aboveArtwork = artwork.top - tester.getRect(player).top;
      final underArtwork = title.top - artwork.bottom;
      final underControls = 915 - lastRow.bottom;
      expect(underArtwork, greaterThanOrEqualTo(24));
      expect(
        aboveArtwork,
        moreOrLessEquals(underArtwork),
      );
      expect(
        underArtwork,
        moreOrLessEquals(underControls),
      );
    },
  );

  /// Opens the full player of "Null safety deep dive" on a phone, with
  /// [chapters]. Returns its playback.
  Future<FakePlayback> pumpPlayer(
    WidgetTester tester, {
    List<Chapter> chapters = const [],
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final episode = Episode(
      audioUrl: nullSafetyEpisode.audioUrl,
      chapters: chapters,
      duration: nullSafetyEpisode.duration,
      guid: nullSafetyEpisode.guid,
      publishedAt: nullSafetyEpisode.publishedAt,
      title: nullSafetyEpisode.title,
    );
    final app = await pumpApp(
      tester,
      feedFetcher: FakeFeedFetcher(
        feed: PodcastFeed(
          episodes: [episode],
          podcast: dartPodcast,
        ),
      ),
    );
    await openDartWeekly(tester);
    await tester.episode('Null safety deep dive').tap();
    await tester.episode('Null safety deep dive').openPlayer();
    return app.playback;
  }

  testWidgets(
    'the full player: the same gap between the titles, the seek '
    'bar with its times, and the buttons',
    (tester) async {
      final player = find.byType(PlayerScreen);
      await pumpPlayer(tester);
      Rect rectOf(Finder finder) {
        return tester.getRect(find.descendant(matching: finder, of: player).first);
      }

      final podcast = rectOf(find.text('Dart Weekly'));
      // The track: 4 px in the middle of the slider.
      final track = Rect.fromCenter(
        center: rectOf(find.byType(Slider)).center,
        height: 4,
        width: 1,
      );
      final times = rectOf(find.text('0:00'));
      final icons = rectOf(
        find.descendant(
          matching: find.byType(Icon),
          of: find.byTooltip('Playback speed'),
        ),
      );

      expect(
        track.top - podcast.bottom,
        moreOrLessEquals(24, epsilon: _subPixel),
      );
      expect(
        icons.top - times.bottom,
        moreOrLessEquals(24, epsilon: _subPixel),
      );
      // The times are close under the track: one block.
      expect(
        times.top - track.bottom,
        moreOrLessEquals(6),
      );
    },
  );

  testWidgets(
    'the chapter is a block of its own, the same gap around it',
    (
      tester,
    ) async {
      final player = find.byType(PlayerScreen);
      final playback = await pumpPlayer(
        tester,
        chapters: const [Chapter(start: Duration.zero, title: 'Welcome')],
      );
      Rect rectOf(Finder finder) {
        return tester.getRect(find.descendant(matching: finder, of: player).first);
      }

      final podcast = rectOf(find.text('Dart Weekly'));
      final chapter = rectOf(find.text('Welcome'));
      final slider = rectOf(find.byType(Slider));
      final trackTop = slider.center.dy - 2;

      expect(
        chapter.top - podcast.bottom,
        moreOrLessEquals(24, epsilon: _subPixel),
      );
      expect(
        trackTop - chapter.bottom,
        moreOrLessEquals(24, epsilon: _subPixel),
      );
      // Under the chapter's button, the track is the slider's: a tap seeks.
      await tester.tapAt(
        Offset(
          chapter.center.dx,
          slider.center.dy,
        ),
      );
      await tester.pumpAndSettle();
      expect(playback.calls.last, startsWith('seek'));
      // The label opens the chapters.
      await tester.tap(find.text('Welcome'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome'), findsNWidgets(2));
    },
  );

  for (final scale in const [1.3, 1.5]) {
    testWidgets(
      'font at $scale×: no time is cut, the chapter stays apart',
      (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final player = find.byType(PlayerScreen);
        await pumpPlayer(
          tester,
          chapters: const [Chapter(start: Duration.zero, title: 'Welcome')],
        );
        Rect rectOf(Finder finder) {
          return tester.getRect(find.descendant(matching: finder, of: player).first);
        }

        final seekBar = rectOf(find.byType(SeekBar));
        final times = rectOf(find.text('0:00'));
        expect(
          seekBar.height,
          greaterThan(SeekBar.height),
        );
        expect(
          times.bottom,
          lessThanOrEqualTo(seekBar.bottom),
        );
        expect(tester.takeException(), isNull);

        // The seek bar starts under the label: all of the label opens the
        // chapters, and the gap to the track stays.
        final chapter = rectOf(find.text('Welcome'));
        final slider = rectOf(find.byType(Slider));
        expect(
          slider.top,
          greaterThanOrEqualTo(chapter.bottom),
        );
        expect(
          slider.center.dy - SeekBar.trackHeight / 2 - chapter.bottom,
          moreOrLessEquals(24, epsilon: _subPixel),
        );
        await tester.tapAt(chapter.bottomCenter - const Offset(0, 1));
        await tester.pumpAndSettle();
        expect(find.text('Welcome'), findsNWidgets(2));
      },
    );
  }

  for (final size in const [
    Size(412, 915), // A phone.
    Size(915, 412), // The phone on its side.
    Size(800, 600),
    Size(1280, 800), // A tablet on its side.
  ]) {
    testWidgets(
      'no texts overlap in the players at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpApp(tester);
        await openDartWeekly(tester);
        await tester.episode('Null safety deep dive').tap();

        final dock = find.byType(SidePlayer).evaluate().isEmpty ? find.byType(MiniPlayer) : find.byType(SidePlayer);
        expect(overlaps(tester, dock), isEmpty);

        // The full player: a tap on the podcast's title in the dock.
        await tester.tap(
          find.descendant(
            matching: find.text('Dart Weekly'),
            of: dock,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          overlaps(tester, find.byType(PlayerScreen)),
          isEmpty,
        );
      },
    );
  }
}
