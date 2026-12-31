/// Every podcast, in rows by category: the subscriptions and the folder on the
/// device. See [LibraryScreen].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/content_message.dart';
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
import 'podcast_rows.dart';
import 'podcasts_folder_screen.dart';
import 'texts.dart';

/// The podcasts in rows, with a card when the folder needs something.
/// Pulling down refreshes all and scans the folder.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final folder = ref.watch(localFolderProvider);
    final subscribed = ref.watch(subscribedPodcastsProvider);
    final sections = librarySections(
      subscribed,
      folder,
      ref.watch(libraryOrderSectionsProvider),
    );

    final Widget content = sections.isEmpty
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
        : PodcastRows(
            onOpen: (podcast) => _open(context, podcast),
            onPhone: onPhone(subscribed, folder),
            sections: sections,
          );

    return Column(
      children: [
        if (_folderCard(context, folder) case final card?)
          Padding(
            padding: const EdgeInsets.fromLTRB(screenMargin, 8, screenMargin, 0),
            child: card,
          ),
        Expanded(
          child: LogoRefresh(
            onRefresh: () => _refresh(ref),
            child: content,
          ),
        ),
      ],
    );
  }

  /// What the folder needs, if anything. Nothing before the user picks one.
  Widget? _folderCard(
    BuildContext context,
    LocalFolderState state,
  ) {
    final folder = state.folder;
    final isLost = state.access == LocalAccess.lost;
    if (folder == null || !isLost && !state.folderMissing) return null;
    return SetupCard(
      action: context.texts.chooseFolder,
      icon: Icons.folder_off_outlined,
      onAction: () => Navigator.of(context).push(PodcastsFolderScreen.route()),
      text: isLost
          ? context.texts.folderLostCard(folder: folder.name.value)
          : context.texts.folderNotFoundCard(folder: folder.value),
    );
  }

  void _open(
    BuildContext context,
    Podcast podcast,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PodcastScreen(podcast: podcast),
      ),
    );
  }

  Future<void> _refresh(WidgetRef ref) {
    return Future.wait([
      ref.read(feedsProvider).refreshAll(ref.read(subscribedPodcastsProvider)),
      ref.read(localLibraryProvider).rescan(),
    ]);
  }
}

/// No podcast at all: where they come from.
class _Empty extends StatelessWidget {
  const _Empty({required this.folder});

  /// Null before the user picks one.
  final RootFolder? folder;

  @override
  Widget build(BuildContext context) {
    return ContentMessage(
      icon: Icons.podcasts,
      text: switch (folder) {
        final folder? => context.texts.libraryEmptyFolder(folder: folder.value),
        null => context.texts.libraryEmpty,
      },
    );
  }
}

/// How many podcasts [librarySections] lists, live: the count in the bar.
int libraryCount(WidgetRef ref) {
  return _inLibrary(
    ref.watch(subscribedPodcastsProvider),
    ref.watch(localFolderProvider),
  ).length;
}

/// The subscriptions and the folder's shows, in the categories of the user. A
/// category with no podcast to show (its folder is gone) stays out.
List<PodcastSection> librarySections(
  List<Podcast> subscribed,
  LocalFolderState folder,
  List<LibrarySection> order,
) {
  final podcasts = {
    for (final podcast in _inLibrary(subscribed, folder)) podcast.feedUrl: podcast,
  };
  final placed = {for (final section in order) ...section.podcasts};
  final others = [
    for (final LibrarySection(:category, :podcasts) in order)
      if (category == null) ...podcasts,
    // None is expected: each podcast has a place.
    for (final podcast in inLibraryOrder(podcasts.values, const {}))
      if (!placed.contains(podcast.feedUrl)) podcast.feedUrl,
  ];
  return [
    for (final section in [
      ...order.where((section) => section.category != null),
      LibrarySection(category: null, podcasts: others),
    ])
      if ([for (final url in section.podcasts) ?podcasts[url]] case final shown when shown.isNotEmpty)
        PodcastSection(
          category: section.category,
          podcasts: shown,
        ),
  ];
}

/// The subscriptions with files in the folder: their linked folder has a show.
Set<FeedUrl> onPhone(
  List<Podcast> subscribed,
  LocalFolderState folder,
) {
  final shows = {
    if (_canRead(folder))
      for (final PodcastFeed(:podcast) in folder.shows ?? const []) podcast.feedUrl,
  };
  return {
    for (final podcast in subscribed)
      if (folder.linkedFolders[podcast.feedUrl] case final linked? when shows.contains(linked.feed)) podcast.feedUrl,
  };
}

bool _canRead(LocalFolderState folder) {
  return folder.access == LocalAccess.granted && !folder.folderMissing;
}

/// The subscriptions, and the folder's shows but those linked to one of
/// them: a podcast and its folder are one tile.
List<Podcast> _inLibrary(
  List<Podcast> subscribed,
  LocalFolderState folder,
) {
  final linked = {
    for (final podcast in subscribed) ?folder.linkedFolders[podcast.feedUrl]?.feed,
  };
  final local = _canRead(folder)
      ? [
          for (final PodcastFeed(:podcast) in folder.shows ?? const [])
            if (!linked.contains(podcast.feedUrl)) podcast,
        ]
      : const <Podcast>[];
  return [...subscribed, ...local];
}
