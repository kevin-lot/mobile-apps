/// The bar at the top of the podcasts.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/home_bar.dart';

import 'app_logo.dart';
import 'texts.dart';

/// The logo, then the buttons of the latest episodes, of the search and of the
/// settings. The tip of the refresh shows it too.
AppBar podcastsBar(
  BuildContext context, {
  required VoidCallback onLatest,
  required VoidCallback onSearch,
  required VoidCallback onSettings,
}) {
  return homeBar(
    context,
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
    logo: (size) => AppLogo(size: size),
    onSettings: onSettings,
  );
}
