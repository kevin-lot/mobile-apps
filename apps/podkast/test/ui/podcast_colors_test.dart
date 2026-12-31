import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/library/cover_seeds.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/providers/services.dart';
import 'package:podkast/src/ui/artwork.dart';
import 'package:podkast/src/ui/podcast_colors.dart';
import 'package:shared_app/providers.dart';
import 'package:shared_testing/real_time.dart';

import '../support/fake_artworks.dart';

void main() {
  late FakeArtworks artworks;
  late ProviderContainer container;

  setUp(() {
    artworks = FakeArtworks();
    container = ProviderContainer(
      overrides: [artworksProvider.overrideWithValue(artworks)],
      retry: noRetry,
    );
  });
  tearDown(() => container.dispose());

  ColorScheme fromTitle() {
    return ColorScheme.fromSeed(
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      seedColor: TitleArtwork.colorOf('Dart Weekly'),
    );
  }

  final cover = ArtworkUrl(
    Uri.file(
      File('test/fixtures/cover.png').absolute.path,
    ),
  );
  final broken = ArtworkUrl(
    Uri.file(
      File('test/fixtures/nope.png').absolute.path,
    ),
  );

  /// The primary colour that [PodcastColors] gives to a podcast with
  /// [artworkUrl], in the first frame.
  Future<Color> pumpShown(
    WidgetTester tester,
    ArtworkUrl? artworkUrl,
  ) async {
    late Color shown;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: PodcastColors(
            podcast: Podcast(
              artworkUrl: artworkUrl,
              feedUrl: FeedUrl(
                Uri.parse(
                  'https://example.com/feed.xml',
                ),
              ),
              title: 'Dart Weekly',
            ),
            child: Builder(
              builder: (context) {
                shown = Theme.of(context).colorScheme.primary;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
    return shown;
  }

  /// The primary colour that [seed] gives.
  Color primaryOf(CoverSeed seed) {
    final colors = SeedColors(brightness: Brightness.light, seed: seed);
    return container.read(seedColorsProvider(colors)).primary;
  }

  /// The primary colour for [artworkUrl], once its cover is read.
  Future<Color> shownFor(
    WidgetTester tester,
    ArtworkUrl? artworkUrl,
  ) async {
    if (artworkUrl != null) {
      // Read first, in real time: image decoding does not progress in the
      // test's fake time.
      final first = CoverRevision(artworkUrl: artworkUrl, revision: 0);
      await tester.runAsync(() async {
        try {
          await container.read(coverSeedProvider(first).future);
        } on CoverNotDecoded {
          // The colour comes from the title then.
        }
      });
    }
    await pumpShown(tester, artworkUrl);
    await tester.pumpAndSettle();
    return pumpShown(tester, artworkUrl);
  }

  testWidgets(
    'from the cover: the colours of fromImageProvider, stored',
    (
      tester,
    ) async {
      final expected = await tester.inRealTime(
        () => ColorScheme.fromImageProvider(
          dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
          provider: ResizeImage(
            FileImage(File(cover.value.toFilePath())),
            height: 48,
            width: 48,
          ),
        ),
      );

      expect(
        await shownFor(tester, cover),
        expected.primary,
      );
      expect(
        expected.primary,
        isNot(fromTitle().primary),
      );
      final seed = container.read(coverSeedsProvider)[cover];
      if (seed == null) fail('The colour of the cover is stored');
      expect(primaryOf(seed), expected.primary);
    },
  );

  testWidgets(
    'a stored colour: in the first frame, the cover not read',
    (
      tester,
    ) async {
      // Stored for a cover that can't be read: only the store can give it.
      final seed = CoverSeed(Colors.teal.toARGB32());
      await container.read(coverSeedsProvider).save(broken, seed);

      final shown = await pumpShown(tester, broken);

      expect(shown, primaryOf(seed));
    },
  );

  testWidgets(
    'the cover changes during the read: nothing stored',
    (
      tester,
    ) async {
      await tester.runAsync(() async {
        final first = CoverRevision(artworkUrl: cover, revision: 0);
        final read = container.read(coverSeedProvider(first).future);
        artworks.change(cover);
        await read;
      });
      expect(
        container.read(coverSeedsProvider)[cover],
        isNull,
      );
    },
  );

  testWidgets(
    'the cover changes: the old colour stays until the new one',
    (
      tester,
    ) async {
      final old = CoverSeed(Colors.teal.toARGB32());
      final read = Completer<CoverSeed>();
      final second = CoverRevision(artworkUrl: cover, revision: 1);
      container.dispose();
      container = ProviderContainer(
        overrides: [
          artworksProvider.overrideWithValue(artworks),
          coverSeedProvider(second).overrideWith((_) => read.future),
        ],
      );
      await container.read(coverSeedsProvider).save(cover, old);
      expect(
        await pumpShown(tester, cover),
        primaryOf(old),
      );

      artworks.change(cover);
      await tester.pump();
      expect(
        await pumpShown(tester, cover),
        primaryOf(old),
      );

      final seed = CoverSeed(Colors.orange.toARGB32());
      read.complete(seed);
      await tester.pumpAndSettle();
      expect(
        await pumpShown(tester, cover),
        primaryOf(seed),
      );
    },
  );

  testWidgets(
    'without a cover, or an unreadable one: the title tile colour',
    (
      tester,
    ) async {
      expect(
        await shownFor(tester, null),
        fromTitle().primary,
      );
      expect(
        await shownFor(tester, broken),
        fromTitle().primary,
      );
      // Not stored: read again at the next start (the network may be back).
      expect(
        container.read(coverSeedsProvider)[broken],
        isNull,
      );
    },
  );

  test(
    'listening colours: started is the main colour, unplayed softer',
    () {
      final scheme = fromTitle();
      expect(scheme.started, scheme.primary);
      expect(scheme.unplayed, isNot(scheme.primary));
    },
  );

  group(
    'a change of podcast',
    () {
      Podcast show(String title) {
        return Podcast(
          feedUrl: FeedUrl(
            Uri.parse(
              'https://example.com/$title.xml',
            ),
          ),
          title: title,
        );
      }

      Color primaryOf(String title) {
        return ColorScheme.fromSeed(
          dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
          seedColor: TitleArtwork.colorOf(title),
        ).primary;
      }

      late Color shown;
      Future<void> pump(
        WidgetTester tester,
        String title, {
        bool reduceMotion = false,
      }) async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(disableAnimations: reduceMotion),
                child: PodcastColors(
                  podcast: show(title),
                  child: Builder(
                    builder: (context) {
                      shown = Theme.of(context).colorScheme.primary;
                      return const SizedBox();
                    },
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(); // The colours of the title, computed.
      }

      testWidgets(
        'fades from one podcast\'s colours to the other',
        (
          tester,
        ) async {
          await pump(tester, 'Alpha');
          await tester.pumpAndSettle();
          expect(shown, primaryOf('Alpha'));

          await pump(tester, 'Omega');
          await tester.pump(PodcastColors.fade ~/ 2);
          expect(shown, isNot(primaryOf('Alpha')));
          expect(shown, isNot(primaryOf('Omega')));

          await tester.pumpAndSettle();
          expect(shown, primaryOf('Omega'));
        },
      );

      testWidgets(
        'without animations, the colours change at once',
        (
          tester,
        ) async {
          await pump(tester, 'Alpha', reduceMotion: true);
          await pump(tester, 'Omega', reduceMotion: true);
          await tester.pump();
          expect(shown, primaryOf('Omega'));
        },
      );
    },
  );
}
