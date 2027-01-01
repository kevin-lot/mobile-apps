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
    final hosts = audioHosts(episodes);
    final audio = hosts.length == 1
        ? hosts.single.host.value
        : hosts.map((h) => '${h.host.value} (${h.episodes})').join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(screenMargin, 0, screenMargin, 8),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          if (feedHost(feedUrl) case final host?)
            _Source(
              Icons.rss_feed,
              context.texts.feedFrom(host: host.value),
            ),
          if (hosts.isNotEmpty)
            _Source(
              Icons.audio_file,
              context.texts.audioFrom(hosts: audio),
            ),
        ],
      ),
    );
  }
}

/// Where the feed or its files come from.
class _Source extends StatelessWidget {
  const _Source(
    this.icon,
    this.text,
  );

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
