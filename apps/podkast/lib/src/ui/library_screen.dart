/// Every podcast in one grid: the subscriptions and the folder on the
/// device. See [LibraryScreen].
library;

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/setup_card.dart';

import '../data/rss_feed.dart';
import '../local/local_library.dart';
import '../models/podcast.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'app_logo.dart';
import 'messages.dart';
import 'podcast/podcast_screen.dart';
import 'podcast_grid.dart';

/// Lets the user pick the podcasts folder, then rescans it. Shared by the
/// settings and the "Folder not found" card.
Future<void> chooseFolder(BuildContext context, WidgetRef ref) async {
  final library = ref.read(localLibraryProvider);
  final pick = ref.read(folderPickerProvider);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final path = await pick(initialDirectory: library.folder);
    if (path != null) await library.changeFolder(path);
  } on PlatformException catch (e) {
    // e.g. a folder on an SD card, which has no plain file path.
    messenger.say('Can’t use this folder: ${e.message}');
  }
}

/// The last part of [folder]'s path: `Podcasts` for
/// `/storage/emulated/0/Podcasts/`.
String folderName(String? folder) =>
    folder
        ?.split('/')
        .lastWhere((part) => part.isNotEmpty, orElse: () => '/') ??
    '';

/// How many podcasts [libraryPodcasts] lists, live: the count in the bar.
int libraryCount(WidgetRef ref) => libraryPodcasts(
  ref.watch(subscribedPodcastsProvider),
  ref.watch(localFolderProvider),
).length;

/// The subscriptions and the folder's shows, in one list sorted by title:
/// a podcast is a podcast, wherever its episodes come from.
List<Podcast> libraryPodcasts(
  List<Podcast> subscribed,
  LocalFolderState folder,
) {
  final local = folder.access == LocalAccess.granted && !folder.folderMissing
      ? [for (final PodcastFeed(:podcast) in folder.shows ?? const []) podcast]
      : const <Podcast>[];
  return [...subscribed, ...local]
    ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
}

/// The podcasts as a grid, with a card when the folder needs something.
/// Pulling down refreshes all and scans the folder.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folder = ref.watch(localFolderProvider);
    final podcasts = libraryPodcasts(
      ref.watch(subscribedPodcastsProvider),
      folder,
    );

    final Widget content = podcasts.isEmpty
        ? LayoutBuilder(
            // Scrollable, so pulling down still rescans.
            builder: (context, constraints) => SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              // At least the screen, to centre it; taller with a large font.
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: _Empty(folder: folder.folder ?? ''),
              ),
            ),
          )
        : PodcastGrid(
            // Pull-to-refresh needs it scrollable even when it fits.
            physics: const AlwaysScrollableScrollPhysics(),
            tiles: [
              for (final podcast in podcasts)
                PodcastTileData(
                  onTap: () => _open(context, podcast),
                  podcast: podcast,
                ),
            ],
          );

    return Column(
      children: [
        if (_folderCard(context, ref, folder) case final card?)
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

  /// What the folder needs, if anything.
  Widget? _folderCard(
    BuildContext context,
    WidgetRef ref,
    LocalFolderState state,
  ) {
    final library = ref.read(localLibraryProvider);
    final folder = state.folder ?? '';
    return switch (state.access) {
      LocalAccess.unknown => null,
      LocalAccess.denied => SetupCard(
        action: 'Allow access',
        icon: Icons.library_music_outlined,
        onAction: library.requestAccess,
        text: 'Podkast needs access to your audio files to read $folder.',
      ),
      LocalAccess.permanentlyDenied => SetupCard(
        action: 'Open settings',
        icon: Icons.library_music_outlined,
        onAction: library.requestAccess,
        text:
            'Access to audio files was refused. Allow “Music and audio” '
            'for Podkast in the system settings to read $folder.',
      ),
      LocalAccess.granted when state.folderMissing => SetupCard(
        action: 'Choose folder',
        icon: Icons.folder_off_outlined,
        onAction: () => chooseFolder(context, ref),
        text: 'Folder not found: $folder',
      ),
      LocalAccess.granted => null,
    };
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

  final String folder;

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
            'subscribe from their page, or copy audio files into $folder, '
            'one subfolder per podcast, then pull down.',
            textAlign: .center,
          ),
        ],
      ),
    ),
  );
}
