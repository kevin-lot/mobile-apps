import 'package:material_ui/material_ui.dart';

import '../models/addresses.dart';
import '../models/podcast.dart';
import 'formatting.dart';

final _www = RegExp(r'^www\.');

/// The directories that found a result, one per line, small, at the end of
/// its row.
class FoundBy extends StatelessWidget {
  const FoundBy(this.sources, {super.key});

  final Set<DirectorySource> sources;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: .end,
      mainAxisAlignment: .center,
      children: [
        for (final source in DirectorySource.values)
          if (sources.contains(source)) Text(source.label, style: style),
      ],
    );
  }
}

/// The feed's host, without `www.`.
String feedHost(FeedUrl feedUrl) => feedUrl.value.host.replaceFirst(_www, '');

/// What tells apart a show listed under many feeds. For example:
/// "91 episodes · 25 Nov 2026 · host" (count, last episode, feed host).
String resultDetails(Podcast podcast) => [
  if (podcast.episodeCount case final count?) formatEpisodeCount(count),
  if (podcast.lastEpisodeAt case final date?) formatDate(date),
  feedHost(podcast.feedUrl),
].join(' · ');
