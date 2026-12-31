/// "Latest episodes": what came out across the subscriptions, newest
/// first.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/content_message.dart';
import 'package:shared_ui/list_divider.dart';

import '../providers/feeds.dart';
import 'app_logo.dart';
import 'motion.dart';
import 'player/player_frame.dart';
import 'podcast/episode_tile.dart';
import 'podcast_colors.dart';
import 'texts.dart';

/// The 100 latest episodes of the subscriptions, each with its podcast's
/// artwork, title and colours; play, queue or download them from here.
class LatestEpisodesScreen extends ConsumerWidget {
  const LatestEpisodesScreen({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const LatestEpisodesScreen());
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final latest = ref.watch(latestEpisodesProvider);
    return PlayerFrame(
      builder: (context, bottomBar) => Scaffold(
        appBar: AppBar(
          title: Text(
            context.texts.latestEpisodes,
          ),
        ),
        body: LogoRefresh(
          refreshing: latest.value == null && !latest.hasError,
          child: switch (latest.value) {
            null when latest.hasError => ContentMessage.failed(
              onRetry: () => ref.invalidate(latestEpisodesProvider),
              text: context.texts.episodesNotLoaded,
            ),
            // The loader is above.
            null => const SizedBox.expand(),
            [] => ContentMessage(
              icon: Icons.crisis_alert_outlined,
              text: context.texts.latestEpisodesNone,
            ),
            final items => EntranceStagger(
              child: ListView.separated(
                itemBuilder: (_, i) => Entrance(
                  index: i,
                  child: PodcastColors(
                    podcast: items[i].podcast,
                    child: EpisodeTile(
                      item: items[i],
                      readOnly: false,
                      showPodcast: true,
                    ),
                  ),
                ),
                itemCount: items.length,
                separatorBuilder: (_, _) => const ListDivider(),
              ),
            ),
          },
        ),
        bottomNavigationBar: bottomBar,
      ),
    );
  }
}
