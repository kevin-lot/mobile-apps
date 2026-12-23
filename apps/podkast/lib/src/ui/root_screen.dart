import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/home_bar.dart';

import 'app_logo.dart';
import 'common.dart';
import 'discover_screen.dart';
import 'latest_episodes_screen.dart';
import 'library_screen.dart';
import 'player/player_frame.dart';
import 'settings_screen.dart';

/// The first screen: every podcast in one grid. The logo opens the settings.
class RootScreen extends ConsumerWidget {
  const RootScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PlayerFrame(
      builder: (context, bottomBar) => Scaffold(
        appBar: homeBar(
          context,
          actions: [
            IconButton(
              icon: const Icon(Icons.crisis_alert_outlined),
              onPressed: () =>
                  Navigator.of(context).push(LatestEpisodesScreen.route()),
              tooltip: 'Latest episodes',
            ),
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const DiscoverScreen()),
              ),
              tooltip: 'Find podcasts',
            ),
          ],
          logo: (size) => AppLogo(size: size),
          onSettings: () => Navigator.of(context).push(SettingsScreen.route()),
          title: CountedTitle(
            count: libraryCount(ref),
            style: Theme.of(context).textTheme.titleMedium,
            title: 'Podcasts',
          ),
        ),
        body: const LibraryScreen(),
        // Same bar as on a podcast's screen.
        bottomNavigationBar: bottomBar,
      ),
    );
  }
}
