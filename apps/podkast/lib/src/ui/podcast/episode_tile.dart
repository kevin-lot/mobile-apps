/// One episode row: badges, progress, play button and menu.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../db/database.dart' show DownloadStatus;
import '../../library/downloads.dart';
import '../../models/podcast_episode.dart';
import '../../playback/listening_history.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../artwork.dart';
import '../badge_span.dart';
import '../formatting.dart';
import '../motion.dart';
import '../podcast_colors.dart';
import '../progress_play_button.dart';
import '../selection_scaffold.dart';
import '../texts.dart';
import 'episode_menu.dart';

/// How faded the rows of played episodes are.
const playedOpacity = 0.45;

/// The state of an episode's download. When it ends, the ring closes, then
/// gives way to the check, which pops in with a bounce.
class DownloadBadge extends StatefulWidget {
  const DownloadBadge({
    super.key,
    required this.download,
  });

  final DownloadInfo download;

  @override
  State<DownloadBadge> createState() {
    return _DownloadBadgeState();
  }
}

class EpisodeTile extends ConsumerWidget {
  const EpisodeTile({
    super.key,
    required this.item,
    required this.readOnly,
    this.selection,
    this.showPodcast = false,
  });

  static const _artworkSize = 40.0;

  final PodcastEpisode item;

  final bool readOnly;

  /// Null: the row cannot be selected. While selecting, the play button and the
  /// menu give way to a check.
  final SelectableRow? selection;

  /// In lists across podcasts: its podcast's artwork and title too.
  final bool showPodcast;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final playback = ref.watch(playbackProvider);
    final PodcastEpisode(:episode, :podcast) = item;
    final canDownload = !episode.audioUrl.isFile;
    // Only what this row shows: it rebuilds when one of these changes.
    final queuedAt = ref.watch(upNextProvider.select((queue) => queue.indexOf(item) + 1));
    final download = ref.watch(downloadInfoProvider(item));
    final isCurrent = ref.watch(nowPlayingProvider.select((current) => current == item));
    final playing = isCurrent && ref.watch(playStateProvider.select((state) => state.isPlaying));
    // The row and its button do the same, each with its own ripple.
    final playOrPause = playing ? ref.watch(episodePlayerProvider).pause : () => playback.playEpisode(item);
    final progress = ref.watch(episodeProgressProvider(item));
    final finished = progress?.isFinished ?? false;
    final inProgress = !finished && progress?.resumePosition != null;
    final left = progress != null && inProgress ? _remaining(progress) : null;

    // The duration measured by the player beats the one from tags.
    final duration = progress?.duration ?? episode.duration;
    final length = switch ((finished, left, duration)) {
      (true, _, _) => context.texts.played,
      (_, final left?, _) => context.texts.timeLeft(time: context.texts.formatDuration(left)),
      (_, _, final duration?) => context.texts.formatDuration(duration),
      _ => null,
    };
    final meta = [
      if (showPodcast) podcast.title,
      if (episode.publishedAt case final date?)
        podcast.feedUrl.isFolder ? context.texts.formatFileDate(date) : context.texts.formatDate(date),
      ?length,
    ].join(' · ');

    final selection = this.selection;
    final selecting = selection?.isSelecting ?? false;
    final colors = Theme.of(context).colorScheme;
    final tile = ListTile(
      leading: switch (selection) {
        final row? when row.isSelecting => SelectionCheck(
          isSelected: row.isSelected,
          size: showPodcast ? _artworkSize : null,
        ),
        _ when showPodcast => Artwork(
          fallbackTitle: podcast.title,
          size: _artworkSize,
          url: podcast.artworkUrl,
        ),
        _ => null,
      },
      onLongPress: selection?.onLongPress,
      onTap: switch (selection) {
        final row? when row.isSelecting => row.onSelect,
        _ when !readOnly => playOrPause,
        _ => null,
      },
      selected: switch (selection) {
        final row? when row.isSelecting => row.isSelected,
        _ => isCurrent,
      },
      selectedTileColor: selecting ? SelectionCheck.rowColor(context) : null,
      // Badges inline with the date and duration: on a narrow row the
      // line wraps, it never drops the duration.
      subtitle: Text.rich(
        TextSpan(
          children: [
            if (queuedAt > 0) BadgeSpan(_QueuedBadge(position: queuedAt)),
            if (canDownload && download != null) BadgeSpan(DownloadBadge(download: download)),
            TextSpan(text: meta),
          ],
        ),
      ),
      title: Text(
        episode.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: readOnly || selecting
          ? null
          : Row(
              mainAxisSize: .min,
              children: [
                IconButton(
                  // Saved progress: recorded when playback starts,
                  // then every 5 s while playing.
                  icon: ProgressPlayIcon(
                    // As on the podcast's tile: started, or not played.
                    color: finished
                        ? null
                        : inProgress
                        ? colors.started
                        : colors.unplayed,
                    fraction: finished ? 1 : progress?.fraction ?? 0,
                    icon: playing
                        ? Icons.pause
                        : finished
                        ? Icons.check
                        : Icons.play_arrow,
                  ),
                  iconSize: 36,
                  onPressed: playOrPause,
                  tooltip: playing
                      ? context.texts.pause
                      : inProgress
                      ? context.texts.resume
                      : context.texts.play,
                ),
                EpisodeMenu(
                  canDownload: canDownload,
                  download: download,
                  item: item,
                ),
              ],
            ),
    );
    // The row's own surface. If not, the ListTile paints on the page's
    // Material, which does not stretch with the row past an end.
    final row = Material(
      type: MaterialType.transparency,
      child: tile,
    );
    // Played: the whole row fades, text and buttons, so it stands out
    // (buttons still work). Not while it's the episode in the player.
    return finished && !isCurrent && !selecting ? Opacity(opacity: playedOpacity, child: row) : row;
  }

  Duration? _remaining(EpisodeProgress progress) {
    final total = progress.duration ?? item.episode.duration;
    if (total == null) return null;
    final left = total - progress.position;
    return left.isNegative ? Duration.zero : left;
  }
}

class _DownloadBadgeState extends State<DownloadBadge> with SingleTickerProviderStateMixin {
  static const _burst = Duration(milliseconds: 500);

  /// The part of [_end] where the ring closes, before the burst.
  static final _closes = ProgressRing.glide.inMilliseconds / (ProgressRing.glide + _burst).inMilliseconds;

  /// The end of a download: the ring closes, then bursts out while the
  /// check pops in. Not a fade: on a badge this small, a fade does not show.
  late final _end = AnimationController(
    duration: ProgressRing.glide + _burst,
    vsync: this,
  );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _end,
      builder: (context, _) {
        final status = widget.download.status;
        final ending = _end.isAnimating;
        final burst = ending ? ((_end.value - _closes) / (1 - _closes)).clamp(0.0, 1.0) : 0.0;
        final ring = status == DownloadStatus.downloading || ending;
        // The icon beside the ring, or in its place: none while downloading.
        final hasIcon = ending ? burst > 0 : status != DownloadStatus.downloading;
        // Keys: the ring keeps its state (where it glides from) as the check
        // comes in.
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (ring)
              Opacity(
                key: const ValueKey('ring'),
                opacity: 1 - burst,
                child: Transform.scale(
                  scale: 1 + 0.8 * Curves.easeOut.transform(burst),
                  child: _DownloadRing(
                    closed: ending,
                    progress: widget.download.progress,
                  ),
                ),
              ),
            if (hasIcon)
              Transform.scale(
                key: const ValueKey('icon'),
                scale: ending ? Curves.elasticOut.transform(burst) : 1,
                child: _DownloadIcon(failed: !ending && status == DownloadStatus.failed),
              ),
          ],
        );
      },
    );
  }

  @override
  void didUpdateWidget(DownloadBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ended =
        oldWidget.download.status == DownloadStatus.downloading && widget.download.status == DownloadStatus.done;
    if (!ended || animationsOff(context)) return;
    _end.forward(from: 0);
  }

  @override
  void dispose() {
    _end.dispose();
    super.dispose();
  }
}

/// The end of a download: a check, or an error.
class _DownloadIcon extends StatelessWidget {
  const _DownloadIcon({required this.failed});

  final bool failed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Icon(
      failed ? Icons.error_outline : Icons.download_done,
      color: failed ? colors.error : colors.primary,
      semanticLabel: failed ? context.texts.downloadFailed : context.texts.downloaded,
      size: 16,
    );
  }
}

/// The play button's ring, small: fills as the file arrives (the stock
/// "downloading" icon has a dashed circle of its own).
class _DownloadRing extends StatelessWidget {
  const _DownloadRing({
    required this.closed,
    required this.progress,
  });

  final bool closed;

  /// From 0 to 1. Null while the size is not known.
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: switch (progress) {
        final p? => context.texts.downloadingPercent(percent: (p * 100).round()),
        null => context.texts.downloading,
      },
      child: ProgressRing(
        fraction: closed ? 1 : progress ?? 0,
        size: 18,
        strokeWidth: 2,
        child: Icon(
          Icons.arrow_downward,
          color: Theme.of(context).colorScheme.primary,
          semanticLabel: context.texts.downloading,
          size: 11,
        ),
      ),
    );
  }
}

/// Marks an episode waiting in the queue, with its place in line.
class _QueuedBadge extends StatelessWidget {
  const _QueuedBadge({required this.position});

  final int position;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Tooltip(
      message: context.texts.inQueue(position: position),
      child: Row(
        mainAxisSize: .min,
        children: [
          Icon(
            Icons.queue_music,
            color: color,
            size: 16,
          ),
          const SizedBox(width: 2),
          Text(
            '$position',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
