/// Where a podcast comes from: its feed's server and its audio files'.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';

import '../../data/audio_source.dart';
import '../../models/addresses.dart';
import '../../models/episode.dart';
import '../search_result_details.dart' show feedHost;
import '../texts.dart';

/// The feed's host and the audio hosts under a podcast's header. The audio
/// host tells if the files can go away with a small server.
class FeedSources extends StatelessWidget {
  const FeedSources({
    super.key,
    required this.episodes,
    required this.feedUrl,
  });

  final List<Episode> episodes;
  final FeedUrl feedUrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final hosts = audioHosts(episodes);
    final audio = hosts.length == 1
        ? hosts.single.host.value
        : hosts.map((h) => '${h.host.value} (${h.episodes})').join(' · ');
    Widget line(
      IconData icon,
      String text,
    ) {
      return Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(
          children: [
            Icon(icon, color: style?.color, size: 14),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(screenMargin, 0, screenMargin, 8),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          if (feedHost(feedUrl) case final host?)
            line(
              Icons.rss_feed,
              context.texts.feedFrom(host: host.value),
            ),
          if (hosts.isNotEmpty)
            line(
              Icons.audio_file,
              context.texts.audioFrom(hosts: audio),
            ),
        ],
      ),
    );
  }
}
