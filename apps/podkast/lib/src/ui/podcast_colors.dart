/// A podcast's colours, shared by its tile and its page: see
/// [podcastColors].
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_color_utilities/material_color_utilities.dart' show QuantizerCelebi;
import 'package:material_color_utilities/material_color_utilities.dart' show Score;
import 'package:material_ui/material_ui.dart';
import 'package:shared_app/providers.dart';
import 'package:shared_result/result.dart';

import '../library/cover_seeds.dart';
import '../models/addresses.dart';
import '../models/podcast.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'artwork.dart';
import 'motion.dart';

/// The image of a cover, and how many times it changed.
extension type const CoverRevision._(
  ({ArtworkUrl artworkUrl, int revision}) _value,
) {
  const CoverRevision({
    required ArtworkUrl artworkUrl,
    required int revision,
  }) : this._((artworkUrl: artworkUrl, revision: revision));

  ArtworkUrl get artworkUrl {
    return _value.artworkUrl;
  }

  int get revision {
    return _value.revision;
  }
}

extension type const SeedColors._(
  ({Brightness brightness, CoverSeed seed}) _value,
) {
  const SeedColors({
    required Brightness brightness,
    required CoverSeed seed,
  }) : this._((brightness: brightness, seed: seed));

  Brightness get brightness {
    return _value.brightness;
  }

  CoverSeed get seed {
    return _value.seed;
  }
}

/// The dominant colour of a cover at its revision, read at 48 px.
/// [CoverSeeds] keeps it, so later starts do not read the cover again.
final coverSeedProvider = FutureProvider.family<CoverSeed, CoverRevision>((
  ref,
  cover,
) async {
  final CoverRevision(:artworkUrl, :revision) = cover;
  final artworks = ref.watch(artworksProvider);
  final source = ArtworkImage(artworks, artworkUrl);
  final small = ResizeImage(source, height: 48, width: 48);
  final image = valueOrThrow(await _decode(small));
  try {
    final bytes = await image.toByteData();
    if (bytes == null) throw StateError('No pixels in $artworkUrl');
    final quantized = await QuantizerCelebi().quantize(bytes.buffer.asUint32List(), 128);
    final best = Score.score(
      {
        for (final MapEntry(:key, :value) in quantized.colorToCount.entries) _argbFromAbgr(key): value,
      },
      desired: 1,
    );
    final seed = CoverSeed(best.first);
    // The image changed during the read: the next revision stores its colour.
    if (artworks.revisionOf(artworkUrl) == revision) {
      await ref.read(coverSeedsProvider).save(artworkUrl, seed);
    }
    return seed;
  } finally {
    image.dispose();
  }
});

/// A podcast's colour scheme from its seed, readable for the brightness, with
/// the seed kept close (`fidelity`).
final seedColorsProvider = Provider.family<ColorScheme, SeedColors>(
  (ref, colors) => ColorScheme.fromSeed(
    brightness: colors.brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    seedColor: Color(colors.seed.value),
  ),
);

/// The image of a cover does not show, so it gives no colour.
final class CoverNotDecoded implements Failure {
  const CoverNotDecoded(this.cause);

  final String cause;

  @override
  String get message {
    return 'Cover not decoded: $cause';
  }

  @override
  String toString() {
    return message;
  }
}

/// Gives [child] the colours of the podcast in the player. The same widgets
/// without one, so [child] keeps its state when the player empties.
class NowPlayingColors extends ConsumerWidget {
  const NowPlayingColors({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    return PodcastColors(
      podcast: ref.watch(nowPlayingProvider.select((now) => now?.podcast)),
      child: child,
    );
  }
}

/// Gives [child] [podcast]'s colours, with a fade over [fade] at a change.
/// Without a podcast: the colours above it.
class PodcastColors extends ConsumerWidget {
  const PodcastColors({
    super.key,
    required this.child,
    required this.podcast,
  });

  static const fade = Duration(milliseconds: 400);

  final Widget child;
  final Podcast? podcast;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final theme = Theme.of(context);
    final podcast = this.podcast;
    return AnimatedTheme(
      data: podcast == null
          ? theme
          : theme.copyWith(
              colorScheme: podcastColors(
                context,
                ref,
                podcast,
              ),
            ),
      duration: motionDuration(context, fade),
      child: child,
    );
  }
}

/// The colours of listening, the same on a podcast's tile and in its
/// episode list.
extension ListeningColors on ColorScheme {
  /// Episodes started, not finished.
  Color get started {
    return primary;
  }

  /// Episodes not finished at all: the same hue, softer (towards the
  /// scheme's grey).
  Color get unplayed {
    return Color.lerp(primary, onSurfaceVariant, 0.35) ?? primary;
  }
}

/// [podcast]'s colours, from its cover's dominant colour. Without a readable
/// cover, from the colour of its title tile ([TitleArtwork.colorOf]).
ColorScheme podcastColors(
  BuildContext context,
  WidgetRef ref,
  Podcast podcast,
) {
  final theme = Theme.of(context);
  final seed = _seedOf(ref, podcast);
  if (seed == null) return theme.colorScheme;
  final colors = SeedColors(brightness: theme.brightness, seed: seed);
  return ref.watch(seedColorsProvider(colors));
}

/// The pixels come as AABBGGRR: AARRGGBB.
int _argbFromAbgr(int abgr) {
  return (abgr & 0xFF00FF00) | ((abgr & 0xFF) << 16) | ((abgr >> 16) & 0xFF);
}

/// The image of [provider], decoded; at most 5 s.
Future<Result<ui.Image, CoverNotDecoded>> _decode(ImageProvider provider) {
  const timeout = Duration(seconds: 5);
  final decoded = Completer<Result<ui.Image, CoverNotDecoded>>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      stream.removeListener(listener);
      decoded.complete(Ok(info.image));
    },
    onError: (error, _) {
      stream.removeListener(listener);
      decoded.complete(Err(CoverNotDecoded('$error')));
    },
  );
  stream.addListener(listener);
  return decoded.future.timeout(
    timeout,
    onTimeout: () {
      stream.removeListener(listener);
      return const Err(CoverNotDecoded('Too slow'));
    },
  );
}

/// [podcast]'s seed colour; null while its cover is read.
CoverSeed? _seedOf(
  WidgetRef ref,
  Podcast podcast,
) {
  final fromTitle = CoverSeed(TitleArtwork.colorOf(podcast.title).toARGB32());
  final url = podcast.artworkUrl;
  if (url == null) return fromTitle;
  final revision = ref.watch(artworkRevisionProvider(url));
  // Read, not watched: a new colour comes through coverSeedProvider.
  final stored = ref.read(coverSeedsProvider)[url];
  if (stored != null && revision == 0) return stored;
  final cover = CoverRevision(artworkUrl: url, revision: revision);
  // The old colour stays while the new one is read.
  return switch (ref.watch(coverSeedProvider(cover))) {
    AsyncData(:final value) => value,
    AsyncError() => stored ?? fromTitle,
    _ => stored,
  };
}
