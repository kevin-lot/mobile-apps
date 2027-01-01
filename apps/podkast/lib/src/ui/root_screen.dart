import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';

import '../providers/services.dart';
import 'discover_screen.dart';
import 'latest_episodes_screen.dart';
import 'library_screen.dart';
import 'player/player_frame.dart';
import 'podcasts_bar.dart';
import 'settings_screen.dart';
import 'shared_podcasts_screen.dart';

/// The first screen: every podcast, by category.
class RootScreen extends ConsumerStatefulWidget {
  const RootScreen({super.key});

  @override
  ConsumerState<RootScreen> createState() {
    return _RootScreenState();
  }
}

class _RootScreenState extends ConsumerState<RootScreen> {
  /// A link brings the app to the front, or starts it.
  late final AppLifecycleListener _lifecycle;

  @override
  Widget build(BuildContext context) {
    return PlayerFrame(
      builder: (context, bottomBar) => Scaffold(
        appBar: PodcastsBar(
          isLow: isLandscape(context),
          onLatest: () => Navigator.of(context).push(LatestEpisodesScreen.route()),
          onSearch: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const DiscoverScreen(),
            ),
          ),
          onSettings: () => Navigator.of(context).push(SettingsScreen.route()),
        ),
        body: const LibraryScreen(),
        // Same bar as on a podcast's screen.
        bottomNavigationBar: bottomBar,
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _openLink);
    unawaited(_openLink());
  }

  Future<void> _openLink() async {
    final link = await ref.read(openedLinkProvider).take();
    if (link != null && mounted) openShareLink(context, link);
  }
}
