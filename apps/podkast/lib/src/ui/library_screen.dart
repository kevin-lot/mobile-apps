/// Every podcast in one grid: the subscriptions and the folder on the
/// device. See [LibraryScreen].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/setup_card.dart';

import '../data/rss_feed.dart';
import '../library/library_order.dart';
import '../local/local_library.dart';
import '../models/addresses.dart';
import '../models/paths.dart';
import '../models/podcast.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'app_logo.dart';
import 'podcast/podcast_screen.dart';
import 'podcast_grid.dart';
import 'settings_screen.dart';

/// The podcasts as a grid, with a card when the folder needs something.
/// Pulling down refreshes all and scans the folder.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folder = ref.watch(localFolderProvider);
    final subscribed = ref.watch(subscribedPodcastsProvider);
    final podcasts = libraryPodcasts(
      subscribed,
      folder,
      ref.watch(libraryPositionsProvider),
    );
    final linked = onPhone(subscribed, folder);

    final Widget content = podcasts.isEmpty
        ? LayoutBuilder(
            // Scrollable, so pulling down still rescans.
            builder: (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              // At least the screen, to centre it; taller with a large font.
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: _Empty(folder: folder.folder),
              ),
            ),
          )
        : PodcastGrid(
            // Pull-to-refresh needs it scrollable even when it fits.
            physics: const AlwaysScrollableScrollPhysics(),
            onMove: (from, to) =>
                ref.read(libraryOrderProvider).move(podcasts, from, to),
            tiles: [
              for (final podcast in podcasts)
                PodcastTileData(
                  onPhone: linked.contains(podcast.feedUrl),
                  onTap: () => _open(context, podcast),
                  podcast: podcast,
                ),
            ],
          );

    return Column(
      children: [
        if (_folderCard(context, folder) case final card?)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              screenMargin,
              8,
              screenMargin,
              0,
            ),
            child: card,
          ),
        Expanded(
          child: LogoRefresh(onRefresh: () => _refresh(ref), child: content),
        ),
      ],
    );
  }

  /// What the folder needs, if anything. Nothing before the user picks one.
  Widget? _folderCard(BuildContext context, LocalFolderState state) {
    final folder = state.folder;
    final isLost = state.access == LocalAccess.lost;
    if (folder == null || !isLost && !state.folderMissing) return null;
    return SetupCard(
      action: 'Choose folder',
      icon: Icons.folder_off_outlined,
      onAction: () =>
          Navigator.of(context)
              .push(SettingsScreen.route(target: SettingsScreen.folderLine)),
      text: isLost
          ? 'Podkast has no more access to ${folder.name.value}. Choose the '
                'folder again to see its podcasts.'
          : 'Folder not found: ${folder.value}',
    );
  }

  void _open(BuildContext context, Podcast podcast) => Navigator.of(context)
      .push(
        MaterialPageRoute<void>(
          builder: (_) => PodcastScreen(podcast: podcast),
        ),
      );

  Future<void> _refresh(WidgetRef ref) => Future.wait([
    ref.read(feedsProvider).refreshAll(ref.read(subscribedPodcastsProvider)),
    ref.read(localLibraryProvider).rescan(),
  ]);
}

/// No podcast at all: where they come from.
class _Empty extends StatelessWidget {
  const _Empty({required this.folder});

  /// Null before the user picks one.
  final RootFolder? folder;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.podcasts, size: 48),
          const SizedBox(height: 16),
          Text(
            'No podcasts yet.\n\nTap the search icon to find podcasts and '
            'subscribe from their page, or ${_ownFiles(folder)}',
            textAlign: .center,
          ),
        ],
      ),
    ),
  );
}

/// How many podcasts [libraryPodcasts] lists, live: the count in the bar.
int libraryCount(WidgetRef ref) => _inLibrary(
  ref.watch(subscribedPodcastsProvider),
  ref.watch(localFolderProvider),
).length;

/// The subscriptions and the folder's shows, in one list in the order of the
/// user: a podcast is a podcast, wherever its episodes come from.
List<Podcast> libraryPodcasts(
  List<Podcast> subscribed,
  LocalFolderState folder,
  Map<FeedUrl, int> positions,
) => inLibraryOrder(_inLibrary(subscribed, folder), positions);

/// The subscriptions with files in the folder: their linked folder has a show.
Set<FeedUrl> onPhone(List<Podcast> subscribed, LocalFolderState folder) {
  final shows = {
    if (_canRead(folder))
      for (final PodcastFeed(:podcast) in folder.shows ?? const [])
        podcast.feedUrl,
  };
  return {
    for (final podcast in subscribed)
      if (folder.linkedFolders[podcast.feedUrl] case final linked?
          when shows.contains(linked.feed))
        podcast.feedUrl,
  };
}

bool _canRead(LocalFolderState folder) =>
    folder.access == LocalAccess.granted && !folder.folderMissing;

/// The subscriptions, and the folder's shows but those linked to one of
/// them: a podcast and its folder are one tile.
List<Podcast> _inLibrary(List<Podcast> subscribed, LocalFolderState folder) {
  final linked = {
    for (final podcast in subscribed)
      ?folder.linkedFolders[podcast.feedUrl]?.feed,
  };
  final local = _canRead(folder)
      ? [
          for (final PodcastFeed(:podcast) in folder.shows ?? const [])
            if (!linked.contains(podcast.feedUrl)) podcast,
        ]
      : const <Podcast>[];
  return [...subscribed, ...local];
}

/// How to see the audio files of the user.
String _ownFiles(RootFolder? folder) => folder == null
    ? 'choose a folder of audio files in the settings.'
    : 'copy audio files into ${folder.value}, one subfolder per podcast, then pull '
          'down.';
