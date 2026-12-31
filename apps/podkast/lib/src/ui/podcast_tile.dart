/// A podcast of the library, as its artwork: see [PodcastTile].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/addresses.dart';
import '../models/podcast.dart';
import '../providers/feeds.dart';
import '../providers/state.dart';
import 'artwork.dart';
import 'motion.dart';
import 'podcast_colors.dart';
import 'podcast_tile_marks.dart';

/// The artwork of a podcast under the finger during a drag, raised.
class LiftedArtwork extends StatelessWidget {
  const LiftedArtwork({
    super.key,
    required this.size,
    required this.title,
    required this.url,
  });

  final double size;
  final String title;
  final ArtworkUrl? url;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 1.08,
      child: Material(
        borderRadius: BorderRadius.circular(Artwork.radiusOf(size)),
        clipBehavior: .antiAlias,
        elevation: 8,
        child: Artwork(
          fallbackTitle: title,
          size: size,
          url: url,
        ),
      ),
    );
  }
}

/// The artwork of [podcast], with its marks and its counts; the title is in the
/// tooltip.
class PodcastTile extends ConsumerWidget {
  const PodcastTile({
    super.key,
    required this.onTap,
    required this.podcast,
    required this.size,
    this.lifted = false,
    this.onPhone = false,
    this.tooltip,
  });

  /// Its place during a drag: a shadow of the tile.
  final bool lifted;

  /// It has files in the folder: a podcast of the folder, or one linked to
  /// it. The tile has the folder mark.
  final bool onPhone;

  final VoidCallback onTap;
  final Podcast podcast;
  final double size;

  /// With a drag, the tooltip shows when the tile lifts, not on its own.
  final GlobalKey<TooltipState>? tooltip;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final radius = BorderRadius.circular(Artwork.radiusOf(size));
    final current = ref.watch(nowPlayingProvider.select((now) => now?.podcast.feedUrl == podcast.feedUrl));
    final playing = current && ref.watch(playStateProvider.select((state) => state.isPlaying));
    final counts = ref.watch(listeningCountsProvider.select((all) => all.value?[podcast.feedUrl]));
    final colors = podcastColors(context, ref, podcast);
    final local = onPhone || podcast.feedUrl.isFolder;
    final shown = Tooltip(
      key: tooltip,
      message: podcast.title,
      triggerMode: tooltip == null ? null : .manual,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Stack(
                children: [
                  ArtworkHero(
                    feedUrl: podcast.feedUrl,
                    child: Artwork(
                      fallbackTitle: podcast.title,
                      size: size,
                      url: podcast.artworkUrl,
                    ),
                  ),
                  if (local)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: LocalMark(colors: colors),
                    ),
                  if (counts?.fresh case final fresh? when fresh > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: NewBadge(colors: colors, count: fresh),
                    ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: NowPlayingMark(
                        colors: colors,
                        playing: playing,
                        radius: radius,
                        shown: current,
                        size: size,
                      ),
                    ),
                  ),
                ],
              ),
              TileCounts(colors: colors, counts: counts),
            ],
          ),
        ),
      ),
    );
    return lifted ? Opacity(opacity: 0.3, child: shown) : shown;
  }
}
