/// The full player: artwork, chapters, seek bar, speed, sleep timer, queue
/// and Cast.
library;

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/addresses.dart';
import '../../models/podcast_episode.dart';
import '../../playback/playback.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../artwork.dart';
import '../common.dart';
import '../layout.dart';
import '../motion.dart';
import '../podcast_colors.dart';
import 'cast_button.dart';
import 'chapters_sheet.dart';
import 'controls.dart';
import 'player_actions.dart';
import 'seek_bar.dart';

/// The space around the artwork in the full player.
const _artworkPadding = 8.0;

/// Thicker than in the mini player: the artwork is larger.
const _outlineStroke = 4.0;

/// Full-screen player that never scrolls: the artwork takes the room left by
/// the controls. Play/pause and skips sit on it, to give it more room.
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key, this.sheet});

  /// The position of its sheet, 0 closed to 1 open, when it is not in a
  /// route: the mini player shows it so while it is dragged up.
  final Animation<double>? sheet;

  /// The sheet of the player, from the compact player: on the left in
  /// landscape. A [controller] moves it.
  static Route<void> route(
    BuildContext context, {
    AnimationController? controller,
  }) => PlayerDock.of(context) == PlayerDock.side
      ? slideInRoute(
          context,
          (_) => const PlayerScreen(),
          colors: (child) => NowPlayingColors(child: child),
          controller: controller,
        )
      : slideUpRoute(
          context,
          (_) => const NowPlayingColors(child: PlayerScreen()),
          controller: controller,
        );

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

/// The artwork, as large as its space, with see-through play and skip buttons
/// on it. A tap on the artwork plays or pauses.
class _ArtworkWithControls extends ConsumerWidget {
  const _ArtworkWithControls({required this.playback, required this.url});

  static const backgroundAlpha = 0.75;

  /// In the colours, not an [Opacity]. An [Opacity] would draw the buttons off
  /// screen again at each frame of the seek bar.
  static const buttonAlpha = 0.92;

  final Playback playback;
  final ArtworkUrl? url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return FittedSquare(
      builder: (side) => Stack(
        alignment: Alignment.center,
        children: [
          GestureDetector(
            onTap: () => togglePlay(ref, playback),
            child: _RestsInPause(
              child: PlayedOutline(
                builder: (inner) => Artwork(size: inner, url: url),
                size: side,
                strokeWidth: _outlineStroke,
              ),
            ),
          ),
          // Scaled down on a small artwork (landscape).
          Padding(
            padding: const EdgeInsets.all(16),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(48),
                  color: colors.surface.withValues(alpha: backgroundAlpha),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  child: Theme(
                    // The filled play button, and the skip icons.
                    data: theme.copyWith(
                      colorScheme: colors.copyWith(
                        onSurfaceVariant: colors.onSurfaceVariant.withValues(
                          alpha: buttonAlpha,
                        ),
                        primary: colors.primary.withValues(alpha: buttonAlpha),
                      ),
                    ),
                    child: TransportButtons(large: true, playback: playback),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      hug: true,
    );
  }
}

/// The artwork grows as its sheet rises from the bottom. Not from the left:
/// a scale from its top would look like a zoom from a corner.
class _GrowsWithSheet extends StatelessWidget {
  const _GrowsWithSheet({required this.child, required this.sheet});

  /// The size of the artwork when the sheet starts to rise.
  static const _from = 0.4;

  final Widget child;

  /// 0 closed to 1 open.
  final Animation<double>? sheet;

  @override
  Widget build(BuildContext context) {
    final animation = sheet;
    if (animation == null) return child;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(animation.value.clamp(0, 1));
        return Transform.scale(
          alignment: Alignment.topCenter,
          scale: _from + (1 - _from) * t,
          child: child,
        );
      },
      child: child,
    );
  }
}

/// Seek bar and buttons of the full player, under the [_Titles] unless
/// [withTitles] is false (landscape: they're under the artwork).
class _PlayerControls extends ConsumerWidget {
  const _PlayerControls({
    required this.nowPlaying,
    required this.playback,
    this.withTitles = true,
  });

  /// Between the blocks that the eye sees: the artwork, the titles, the seek
  /// bar with its times, and the buttons. Also under the last row.
  static const gap = 24.0;

  final PodcastEpisode nowPlaying;
  final Playback playback;
  final bool withTitles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: .min,
      children: [
        if (withTitles) ...[
          // With the artwork's padding: [_PlayerControls.gap].
          const SizedBox(height: gap - _artworkPadding),
          _Titles(nowPlaying: nowPlaying),
        ],
        _SeekBlock(playback: playback, spaced: withTitles),
        // To the icons: their ink is above them.
        const SizedBox(height: gap - LabelledIcon.inset),
        // With a larger font, the row gets smaller to fit, not past the
        // screen. If not, it takes the full width.
        LayoutBuilder(
          builder: (context, box) => FittedBox(
            fit: BoxFit.scaleDown,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: box.maxWidth),
              child: Row(
                mainAxisAlignment: .spaceEvenly,
                spacing: LabelledIcon.gap,
                children: [
                  SpeedButton(playback: playback),
                  BoostButton(playback: playback),
                  SleepTimerButton(playback: playback),
                  QueueButton(playback: playback),
                  CastButton(nowPlaying: nowPlaying, playback: playback),
                ],
              ),
            ),
          ),
        ),
        switch (ref.watch(playbackStatusProvider.select((s) => s.error))) {
          null => SizedBox(height: withTitles ? gap : 0),
          final error => Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              error,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
              textAlign: .center,
            ),
          ),
        },
      ],
    );
  }
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  /// The last episode shown: it stays while the player closes at the end.
  PodcastEpisode? _shown;

  @override
  Widget build(BuildContext context) {
    final playback = ref.watch(playbackProvider);
    final nowPlaying = _shown = ref.watch(nowPlayingProvider) ?? _shown;
    final sheet = widget.sheet;
    // In its route, not while dragged up. Nothing left to play: the player
    // and its "Up next" close, back to the screen under them.
    if (sheet == null) {
      ref.listen(nowPlayingProvider, (before, now) {
        if (before == null || now != null) return;
        closeSlideUps(context);
      });
    }
    return Scaffold(
      body: Builder(
        builder: (context) {
          // Never shown: the player opens only with an episode.
          if (nowPlaying == null) return const SizedBox.shrink();
          final side = PlayerDock.of(context) == PlayerDock.side;
          final artwork = Padding(
            padding: const EdgeInsets.all(_artworkPadding),
            child: _GrowsWithSheet(
              sheet: side ? null : sheet ?? ModalRoute.of(context)?.animation,
              child: _ArtworkWithControls(
                playback: playback,
                url: nowPlaying.artworkUrl,
              ),
            ),
          );
          final controls = _PlayerControls(
            nowPlaying: nowPlaying,
            playback: playback,
            withTitles: !side,
          );
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: side
                  ? Row(
                      children: [
                        // The titles under the artwork, the controls alone
                        // on the right.
                        Expanded(
                          child: Column(
                            mainAxisAlignment: .center,
                            children: [
                              Flexible(child: artwork),
                              _Titles(compact: true, nowPlaying: nowPlaying),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        // Scaled down rather than scrolled on a very low
                        // screen.
                        Expanded(
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: SizedBox(width: 360, child: controls),
                            ),
                          ),
                        ),
                      ],
                    )
                  // The same space above the artwork, under it and under
                  // the controls: [_PlayerControls.gap] and a third each.
                  : Padding(
                      padding: const EdgeInsets.only(
                        top: _PlayerControls.gap - _artworkPadding,
                      ),
                      child: Column(
                        mainAxisAlignment: .spaceEvenly,
                        children: [
                          Flexible(child: artwork),
                          controls,
                        ],
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}

/// Full size while it plays, a little smaller in pause. One animation at each
/// change, not a loop: the screen does not redraw all the time.
class _RestsInPause extends ConsumerWidget {
  const _RestsInPause({required this.child});

  /// The size of the artwork in pause.
  static const paused = 0.88;

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(playbackStatusProvider.select((s) => s.playing));
    return AnimatedScale(
      curve: playing ? Curves.easeOutBack : Curves.easeOutCubic,
      duration: motionDuration(context, const Duration(milliseconds: 400)),
      scale: playing ? 1 : paused,
      child: child,
    );
  }
}

/// The chapter, if any, then the seek bar and its times. [spaced]: [gap]
/// from the titles above to what the eye sees.
class _SeekBlock extends ConsumerWidget {
  const _SeekBlock({required this.playback, required this.spaced});

  /// The touch height of the chapter's button.
  static const chapterHeight = kMinInteractiveDimension;

  final Playback playback;
  final bool spaced;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const gap = _PlayerControls.gap;
    final hasChapters = ref.watch(
      chaptersProvider.select((chapters) => chapters.isNotEmpty),
    );
    final seek = SeekBar(playback: playback);
    // A larger font makes the label higher in a button of the same height.
    final label = scaledLineHeight(
      MediaQuery.textScalerOf(context),
      Theme.of(context).textTheme.labelLarge ?? const TextStyle(),
    );
    final labelTop = (math.max(chapterHeight, label) - label) / 2;
    final Widget block = hasChapters
        ? Stack(
            // Neither is positioned: a larger font makes the block higher.
            alignment: Alignment.topCenter,
            children: [
              ChapterLine(playback: playback),
              // [gap] from the label to the track. The touch areas overlap
              // above the track: there, the slider is on top.
              Padding(
                padding: EdgeInsets.only(
                  top: labelTop + label + gap - SeekBar.trackTop,
                ),
                child: seek,
              ),
            ],
          )
        : seek;
    final above = hasChapters ? labelTop : SeekBar.trackTop;
    return AnimatedSize(
      alignment: Alignment.topCenter,
      curve: Curves.easeOutCubic,
      duration: motionDuration(context, const Duration(milliseconds: 300)),
      child: Padding(
        padding: EdgeInsets.only(top: spaced ? gap - above : 0),
        child: block,
      ),
    );
  }
}

/// The episode and podcast titles; [compact] under the artwork
/// (landscape): one line each.
class _Titles extends StatelessWidget {
  const _Titles({required this.nowPlaying, this.compact = false});

  final bool compact;
  final PodcastEpisode nowPlaying;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: .min,
      children: [
        Text(
          nowPlaying.episode.title,
          maxLines: compact ? 1 : 2,
          overflow: TextOverflow.ellipsis,
          style: compact ? text.titleMedium : text.titleLarge,
          textAlign: .center,
        ),
        const SizedBox(height: 4),
        Text(
          nowPlaying.podcast.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.bodyMedium,
          textAlign: .center,
        ),
      ],
    );
  }
}

/// The height of one line of [style] at the user's font size. From the font
/// size: Android 14 scales a small font more than a large one.
@visibleForTesting
double scaledLineHeight(TextScaler scaler, TextStyle style) {
  final fontSize = style.fontSize ?? 14;
  return scaler.scale(fontSize) * (style.height ?? 1);
}
