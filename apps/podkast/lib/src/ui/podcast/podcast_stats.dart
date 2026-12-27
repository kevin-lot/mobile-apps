/// A podcast's listening summary: played / total, a two-tone bar, time left
/// and its publishing rhythm.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/text_link.dart';

import '../../library/podcast_stats.dart';
import '../../models/podcast.dart';
import '../../providers/feeds.dart';
import '../../providers/state.dart';
import '../formatting.dart';
import '../texts.dart';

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
          offline: ref.watch(offlineCountProvider(podcast)),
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
      label: context.texts.playedOf(played: stats.played, total: stats.total),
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
    required this.offline,
    required this.onTogglePlayed,
    required this.readOnly,
    required this.stats,
  });

  /// The list hides played episodes; [onTogglePlayed] shows them again, or
  /// hides them.
  final bool hidePlayed;

  /// The episodes with a file on the phone.
  final int offline;

  final VoidCallback onTogglePlayed;
  final bool readOnly;
  final PodcastStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final left = context.texts.formatDuration(stats.left);
    final allPlayed = stats.played == stats.total;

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
                      ? TextSpan(
                          text: context.texts.allPlayed(total: stats.total),
                        )
                      : TextSpan(
                          children: [
                            TextSpan(
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                              text: '${stats.played}',
                            ),
                            TextSpan(
                              text:
                                  ' ${context.texts.playedOfTotal(total: stats.total)}',
                            ),
                          ],
                        ),
                  style: text.titleSmall,
                ),
              ),
              // Next to played / total: hide or show them. There, so nothing
              // moves; off with none played. A read-only page plays nothing.
              if (!readOnly || stats.played > 0)
                TextLink(
                  hidePlayed
                      ? context.texts.showPlayed
                      : context.texts.hidePlayed,
                  onPressed: stats.played > 0 ? onTogglePlayed : null,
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
                _Fact(
                  Icons.timelapse,
                  context.texts.inProgressCount(count: stats.started),
                ),
              if (!allPlayed && stats.left > Duration.zero)
                _Fact(
                  Icons.hourglass_bottom,
                  stats.leftIsPartial
                      ? context.texts.timeLeftAtLeast(time: left)
                      : context.texts.timeLeft(time: left),
                ),
              if (offline > 0)
                _Fact(
                  Icons.offline_pin_outlined,
                  context.texts.offlineCount(count: offline),
                ),
              if (stats.cadence case final cadence?)
                _Fact(
                  Icons.event_repeat,
                  formatCadence(context.texts, cadence),
                ),
              if (stats.firstPublished case final first?)
                _Fact(
                  Icons.calendar_today_outlined,
                  context.texts.since(year: first.year),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Daily", "Weekly", "Every 2 weeks", "Monthly" or "Every ~10 days".
String formatCadence(PodkastTexts texts, Duration cadence) {
  final days = cadence.inHours / 24;
  if (days < 1.5) return texts.daily;
  if (days >= 6 && days <= 8) return texts.weekly;
  if (days >= 13 && days <= 16) return texts.everyTwoWeeks;
  if (days >= 27 && days <= 32) return texts.monthly;
  return texts.everyDays(days: days.round());
}
