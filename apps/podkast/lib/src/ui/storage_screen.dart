import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/content_message.dart';
import 'package:shared_ui/list_divider.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/swipe_to_remove.dart';

import '../db/database.dart' show DownloadStatus;
import '../library/downloads.dart';
import '../local/local_library.dart';
import '../models/addresses.dart';
import '../models/podcast_episode.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'delete_episode.dart';
import 'episode_row.dart';
import 'formatting.dart';
import 'podcast/episode_tile.dart';
import 'selection_bar.dart';
import 'selection_scaffold.dart';
import 'texts.dart';

/// Every download, done or not, to free up space:
/// design/podkast/feature/storage.md.
class StorageScreen extends ConsumerStatefulWidget {
  const StorageScreen({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const StorageScreen());
  }

  @override
  ConsumerState<StorageScreen> createState() {
    return _StorageScreenState();
  }
}

/// A download: its state, and the size or the progress.
class _DownloadRow extends StatelessWidget {
  const _DownloadRow({
    required this.info,
    required this.selection,
  });

  final DownloadInfo info;
  final SelectableRow selection;

  @override
  Widget build(BuildContext context) {
    return EpisodeRow(
      badge: DownloadBadge(download: info),
      detail: switch (info.status) {
        DownloadStatus.done => context.texts.formatBytes(info.totalBytes ?? info.receivedBytes),
        DownloadStatus.downloading => switch (info.progress) {
          final p? => context.texts.downloadingPercent(percent: (p * 100).round()),
          null => context.texts.downloading,
        },
        DownloadStatus.failed => context.texts.downloadFailed,
      },
      item: info.item,
      // A tap does nothing outside a selection: the list does not play.
      selection: selection,
    );
  }
}

class _StorageScreenState extends ConsumerState<StorageScreen> {
  /// "By podcast"; at each opening, the newest first.
  var _byPodcast = false;

  @override
  Widget build(BuildContext context) {
    final downloads = ref.watch(downloadsProvider);
    final DownloadList(all: newest, :bytesOnDisk) = ref.watch(downloadListProvider);
    final items = _byPodcast
        ? byPodcast(
            newest,
            ref.watch(libraryPositionsProvider),
            ref.read(localLibraryProvider),
          )
        : newest;
    final messenger = ScaffoldMessenger.of(context);
    final texts = context.texts;
    void delete(Iterable<PodcastEpisode> deleted) {
      // No context: the page may be closed.
      unawaited(
        deleteWithUndo(
          deleted,
          downloads: downloads,
          messenger: messenger,
          texts: texts,
        ),
      );
    }

    // No compact player, as in the settings it comes from.
    return SelectionScaffold(
      body: (rowOf) => items.isEmpty
          ? ContentMessage(
              icon: Icons.smartphone,
              text: texts.storageEmpty,
            )
          : ListView.builder(
              itemBuilder: (context, index) {
                if (index == 0) {
                  return SectionHeading(
                    texts.storageUsed(
                      count: items.length,
                      size: texts.formatBytes(bytesOnDisk),
                    ),
                  );
                }
                final info = items[index - 1];
                final key = info.item.key;
                final selection = rowOf(key);
                final separated = Column(
                  mainAxisSize: .min,
                  children: [
                    _DownloadRow(info: info, selection: selection),
                    // Same separators as the episode lists.
                    if (index < items.length) const ListDivider(),
                  ],
                );
                if (selection.isSelecting) {
                  return KeyedSubtree(key: ValueKey(key), child: separated);
                }
                return SwipeToRemove(
                  key: ValueKey(key),
                  label: texts.deleteFromPhone,
                  onRemove: () async => delete([info.item]),
                  child: separated,
                );
              },
              itemCount: items.length + 1,
            ),
      // A download that ends becomes a file of the folder, with its own key: it
      // leaves the selection.
      listed: [for (final info in items) info.item.key],
      selectionBar: ({required onEnd, required selection}) => SelectionBar(
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () {
              delete([
                for (final DownloadInfo(:item) in items)
                  if (selection.contains(item.key)) item,
              ]);
              onEnd();
            },
            tooltip: texts.deleteFromPhone,
          ),
        ],
        count: selection.count,
        onEnd: onEnd,
      ),
      titleBar: AppBar(
        actions: [
          IconButton(
            icon: Icon(_byPodcast ? Icons.schedule : Icons.sort_by_alpha),
            onPressed: () => setState(() => _byPodcast = !_byPodcast),
            tooltip: _byPodcast ? texts.newestFirst : texts.byPodcast,
          ),
        ],
        title: Text(texts.storage),
      ),
    );
  }
}

/// [items] with the podcasts in the order of the library ([positions]), the
/// order of [items] kept in each. A folder linked to a feed takes its place.
List<DownloadInfo> byPodcast(
  List<DownloadInfo> items,
  Map<FeedUrl, int> positions,
  LocalLibrary library,
) {
  int placeOf(DownloadInfo info) {
    final feed = info.item.podcast.feedUrl;
    final linked = switch (feed.folder) {
      final folder? => library.feedOf(folder),
      null => null,
    };
    // A folder linked to a feed that is not in the library has its own tile.
    return positions[linked] ?? positions[feed] ?? positions.length;
  }

  final indexed = [
    for (final (i, info) in items.indexed) (i: i, info: info, place: placeOf(info)),
  ];
  indexed.sort(
    (a, b) => switch (a.place.compareTo(b.place)) {
      0 => switch (a.info.item.podcast.title.toLowerCase().compareTo(b.info.item.podcast.title.toLowerCase())) {
        0 => a.i.compareTo(b.i),
        final order => order,
      },
      final order => order,
    },
  );
  return [for (final entry in indexed) entry.info];
}
