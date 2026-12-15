/// A podcast's listening summary: played / total, a two-tone bar, time left
/// and its publishing rhythm.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';

import '../../library/podcast_stats.dart';
import '../../models/podcast.dart';
import '../../providers/feeds.dart';
import '../../providers/state.dart';
import '../formatting.dart';

/// "Daily", "Weekly", "Every 2 weeks", "Monthly" or "Every ~10 days".
String formatCadence(Duration cadence) {
  final days = cadence.inHours / 24;
  if (days < 1.5) return 'Daily';
  if (days >= 6 && days <= 8) return 'Weekly';
  if (days >= 13 && days <= 16) return 'Every 2 weeks';
  if (days >= 27 && days <= 32) return 'Monthly';
  return 'Every ~${days.round()} days';
}

/// The summary under a podcast's header, live: updated as episodes are
/// played or downloaded.
class PodcastStatsCard extends ConsumerWidget {
  const PodcastStatsCard({
    super.key,
    required this.podcast,
    this.readOnly = false,
  });

  final Podcast podcast;

  /// The page plays nothing: a button of played that is off stays away.
  final bool readOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(podcastStatsProvider(podcast)).value) {
        final stats? when stats.total > 0 => _StatsView(
          hidePlayed: ref.watch(hidePlayedProvider),
          onTogglePlayed: ref.read(hidePlayedProvider.notifier).toggle,
          readOnly: readOnly,
          stats: stats,
        ),
        _ => const SizedBox.shrink(),
      };
}

/// A small icon and label, muted.
class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: .min,
      children: [
        Icon(icon, color: muted, size: 14),
        const SizedBox(width: 4),
        // Wider than the page with a large font: it goes on two lines.
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: muted),
          ),
        ),
      ],
    );
  }
}

/// Played (solid), in progress (lighter), then the rest: one bar.
class _ProgressStrip extends StatelessWidget {
  const _ProgressStrip({required this.stats});

  final PodcastStats stats;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget part(int flex, Color color) => flex == 0
        ? const SizedBox.shrink()
        : Expanded(
            flex: flex,
            child: ColoredBox(color: color),
          );
    return Semantics(
      label: '${stats.played} of ${stats.total} episodes played',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: SizedBox(
          height: 6,
          child: Row(
            children: [
              part(stats.played, colors.primary),
              part(stats.started, colors.primary.withValues(alpha: 0.4)),
              part(
                stats.total - stats.played - stats.started,
                colors.surfaceContainerHighest,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsView extends StatelessWidget {
  const _StatsView({
    required this.hidePlayed,
    required this.onTogglePlayed,
    required this.readOnly,
    required this.stats,
  });

  /// The list hides played episodes; [onTogglePlayed] shows them again, or
  /// hides them.
  final bool hidePlayed;

  final VoidCallback onTogglePlayed;
  final bool readOnly;
  final PodcastStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final allPlayed = stats.played == stats.total;
    // Greyed as a Material control that is off.
    final linkColor = stats.played > 0
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurface.withValues(alpha: 0.38);

    return Padding(
      padding: const EdgeInsets.fromLTRB(screenMargin, 0, screenMargin, 12),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  allPlayed
                      ? TextSpan(text: 'All ${stats.total} played')
                      : TextSpan(
                          children: [
                            TextSpan(
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                              text: '${stats.played}',
                            ),
                            TextSpan(text: ' / ${stats.total} played'),
                          ],
                        ),
                  style: text.titleSmall,
                ),
              ),
              // Next to played / total: hide them, or show them again. Always
              // there, so the summary does not move; off with nothing played.
              if (!readOnly || stats.played > 0)
                Semantics(
                  button: true,
                  enabled: stats.played > 0,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(4),
                    onTap: stats.played > 0 ? onTogglePlayed : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 6,
                      ),
                      child: Text(
                        hidePlayed ? 'Show played' : 'Hide played',
                        style: text.labelLarge?.copyWith(
                          color: linkColor,
                          decoration: TextDecoration.underline,
                          decorationColor: linkColor,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          _ProgressStrip(stats: stats),
          const SizedBox(height: 8),
          Wrap(
            runSpacing: 4,
            spacing: 14,
            children: [
              if (stats.started > 0)
                _Fact(Icons.timelapse, '${stats.started} in progress'),
              if (!allPlayed && stats.left > Duration.zero)
                _Fact(
                  Icons.hourglass_bottom,
                  '${stats.leftIsPartial ? '≥ ' : ''}'
                  '${formatDuration(stats.left)} left',
                ),
              if (stats.downloaded > 0)
                _Fact(
                  Icons.offline_pin_outlined,
                  '${stats.downloaded} offline',
                ),
              if (stats.cadence case final cadence?)
                _Fact(Icons.event_repeat, formatCadence(cadence)),
              if (stats.firstPublished case final first?)
                _Fact(Icons.calendar_today_outlined, 'Since ${first.year}'),
            ],
          ),
        ],
      ),
    );
  }
}
