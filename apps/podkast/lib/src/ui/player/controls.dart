/// Building blocks shared by the mini, side and full players: titles, progress, play/pause and seek buttons.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/addresses.dart';
import '../../models/podcast_episode.dart';
import '../../playback/audio_player.dart' show fastForwardInterval;
import '../../playback/audio_player.dart' show rewindInterval;
import '../../playback/playback_failure.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../artwork.dart';
import '../motion.dart';
import '../progress_outline.dart';
import '../texts.dart';

/// Icon size of the mini player's buttons.
const miniIconSize = 32.0;

/// Square artwork as large as the space it's given, in a [PlayedOutline].
class FittedArtwork extends StatelessWidget {
  const FittedArtwork({
    super.key,
    required this.url,
  });

  final ArtworkUrl? url;

  @override
  Widget build(BuildContext context) {
    return FittedSquare(
      builder: (side) => PlayedOutline(
        builder: (inner) => Artwork(size: inner, url: url),
        size: side,
      ),
    );
  }
}

/// The largest centred square in its space, filled by [builder]. With [hug],
/// only as high as the square, so a [Flexible] column puts the space elsewhere.
class FittedSquare extends StatelessWidget {
  const FittedSquare({
    super.key,
    required this.builder,
    this.hug = false,
  });

  final Widget Function(double side) builder;
  final bool hug;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.biggest.shortestSide;
        return Align(
          heightFactor: hug ? 1 : null,
          child: SizedBox.square(dimension: side, child: builder(side)),
        );
      },
    );
  }
}

/// What the mini player says when nothing is loaded.
class IdleTitles extends StatelessWidget {
  const IdleTitles({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(
          context.texts.nothingPlaying,
          style: text.titleSmall?.copyWith(color: muted),
        ),
        Text(
          context.texts.pickEpisode,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.bodySmall?.copyWith(color: muted),
        ),
      ],
    );
  }
}

class NowPlayingTitles extends ConsumerWidget {
  const NowPlayingTitles({
    super.key,
    required this.nowPlaying,
  });

  final PodcastEpisode nowPlaying;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final text = Theme.of(context).textTheme;
    final error = ref.watch(playbackStatusProvider.select((s) => s.error));
    final speaker = ref.watch(castStateProvider.select((c) => c.castingTo));
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(
          nowPlaying.episode.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.titleSmall,
        ),
        Text(
          switch ((error, speaker)) {
            (final error?, _) => playbackProblem(context.texts, error),
            (_, final speaker?) => context.texts.onSpeaker(speaker: speaker.name),
            _ => nowPlaying.podcast.title,
          },
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.bodySmall?.copyWith(color: error == null ? null : Theme.of(context).colorScheme.error),
        ),
      ],
    );
  }
}

/// A thin line of the played share. [Axis.vertical] fills from the top down.
class PlaybackProgressBar extends ConsumerWidget {
  const PlaybackProgressBar({
    super.key,
    this.axis = Axis.horizontal,
  });

  static const thickness = 2.0;

  final Axis axis;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final bar = LinearProgressIndicator(
      minHeight: thickness,
      value: ref.watch(playStateProvider.select((state) => state.playedFraction)),
    );
    if (axis == Axis.horizontal) return bar;
    // A quarter turn clockwise: the start of the line goes to the top.
    return RotatedBox(quarterTurns: 1, child: bar);
  }
}

/// The artwork from [builder], in an outline that fills as the episode plays.
class PlayedOutline extends StatelessWidget {
  const PlayedOutline({
    super.key,
    required this.builder,
    required this.size,
    this.strokeWidth = ProgressOutline.defaultStroke,
  });

  /// The artwork, at the side that it gets.
  final Widget Function(double side) builder;

  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    // Built once: the position changes only the outline.
    final artwork = builder(
      ProgressOutline.innerSide(
        size: size,
        strokeWidth: strokeWidth,
      ),
    );
    return Consumer(
      builder: (context, ref, _) => ProgressOutline(
        fraction: ref.watch(playStateProvider.select((state) => state.playedFraction)),
        size: size,
        strokeWidth: strokeWidth,
        child: artwork,
      ),
    );
  }
}

class PlayPauseButton extends ConsumerWidget {
  const PlayPauseButton({
    super.key,
    this.large = false,
  });

  final bool large;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    // Large: filled, a little larger than the 10 s skips.
    final size = large ? 36.0 : miniIconSize;
    if (ref.watch(playStateProvider.select((state) => state.isLoading))) {
      return SizedBox.square(
        // Same footprint as the IconButton it replaces (8 px padding).
        dimension: size + 16,
        child: Padding(
          padding: EdgeInsets.all(large ? 14 : 12),
          child: const CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }
    final playing = ref.watch(playStateProvider.select((state) => state.isPlaying));
    final icon = SwapIcon(playing ? Icons.pause : Icons.play_arrow);
    final tooltip = playing ? context.texts.pause : context.texts.play;
    final onPressed = ref.watch(episodePlayerProvider).toggle;
    return large
        ? IconButton.filled(
            icon: icon,
            iconSize: size,
            onPressed: onPressed,
            tooltip: tooltip,
          )
        : IconButton(
            icon: icon,
            iconSize: size,
            onPressed: onPressed,
            tooltip: tooltip,
          );
  }
}

/// Back 10 s, play/pause, forward 10 s: the full player's (large) and the
/// side player's. Disabled with no episode in the player.
class TransportButtons extends ConsumerWidget {
  const TransportButtons({
    super.key,
    this.large = false,
  });

  final bool large;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final idle = ref.watch(nowPlayingProvider) == null;
    final player = ref.watch(episodePlayerProvider);
    final gap = SizedBox(width: large ? 16 : 0);
    return Row(
      mainAxisAlignment: .center,
      mainAxisSize: .min,
      children: [
        NudgeIconButton(
          direction: AxisDirection.left,
          icon: Icons.replay_10,
          iconSize: miniIconSize,
          onPressed: idle ? null : () => player.seekBy(-rewindInterval),
          tooltip: context.texts.backSeconds(seconds: rewindInterval.inSeconds),
        ),
        gap,
        idle
            ? IconButton(
                icon: const Icon(Icons.play_arrow),
                iconSize: miniIconSize,
                onPressed: null,
                tooltip: context.texts.nothingToPlay,
              )
            : PlayPauseButton(large: large),
        gap,
        NudgeIconButton(
          icon: Icons.forward_10,
          iconSize: miniIconSize,
          onPressed: idle ? null : () => player.seekBy(fastForwardInterval),
          tooltip: context.texts.forwardSeconds(seconds: fastForwardInterval.inSeconds),
        ),
      ],
    );
  }
}

/// Why the player does not play, for the user.
String playbackProblem(
  PodkastTexts texts,
  PlaybackFailure failure,
) {
  return switch (failure) {
    EpisodeNotLoaded(:final cause) => cause ?? texts.playbackFailed,
    PlaybackCut(:final cause) => texts.playbackStopped(cause: cause),
  };
}
