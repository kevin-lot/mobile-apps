/// "Latest episodes": what came out across the subscriptions, newest
/// first.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/load_failed.dart';

import '../providers/feeds.dart';
import 'app_logo.dart';
import 'common.dart';
import 'motion.dart';
import 'player/player_frame.dart';
import 'podcast/episode_tile.dart';
import 'podcast_colors.dart';

/// The 100 latest episodes of the subscriptions, each with its podcast's
/// artwork, title and colours; play, queue or download them from here.
class LatestEpisodesScreen extends ConsumerWidget {
  const LatestEpisodesScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const LatestEpisodesScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(latestEpisodesProvider);
    return PlayerFrame(
      builder: (context, bottomBar) => Scaffold(
        appBar: AppBar(title: const Text('Latest episodes')),
        body: LogoRefresh(
          refreshing: latest.value == null && !latest.hasError,
          child: switch (latest.value) {
            null when latest.hasError => Center(
              child: LoadFailed(
                onRetry: () => ref.invalidate(latestEpisodesProvider),
                text: 'Can’t load episodes.',
              ),
            ),
            // The loader is above.
            null => const SizedBox.expand(),
            [] => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No episodes yet. Subscribe to podcasts to see their '
                  'latest episodes here.',
                  textAlign: TextAlign.center,
                ),
              ),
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
