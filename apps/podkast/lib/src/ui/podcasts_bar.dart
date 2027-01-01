/// The bar at the top of the podcasts: see [PodcastsBar].
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/home_bar.dart';

import 'app_logo.dart';
import 'texts.dart';

/// The logo, then the buttons of the latest episodes, of the search and of the
/// settings. The tip of the refresh shows it too.
class PodcastsBar extends StatelessWidget implements PreferredSizeWidget {
  const PodcastsBar({
    super.key,
    required this.isLow,
    required this.onLatest,
    required this.onSearch,
    required this.onSettings,
  });

  /// As [HomeBar.isLow].
  final bool isLow;

  final VoidCallback onLatest;
  final VoidCallback onSearch;
  final VoidCallback onSettings;

  @override
  Size get preferredSize {
    return Size.fromHeight(HomeBar.heightOf(isLow: isLow));
  }

  @override
  Widget build(BuildContext context) {
    return HomeBar(
      actions: [
        IconButton(
          icon: const Icon(Icons.crisis_alert_outlined),
          onPressed: onLatest,
          tooltip: context.texts.latestEpisodes,
        ),
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: onSearch,
          tooltip: context.texts.findPodcasts,
        ),
      ],
      isLow: isLow,
      logo: (size) => AppLogo(size: size),
      onSettings: onSettings,
    );
  }
}
