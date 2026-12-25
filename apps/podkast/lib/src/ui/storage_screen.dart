import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/text_link.dart';

import '../db/database.dart' show DownloadStatus;
import '../library/downloads.dart';
import '../local/local_library.dart';
import '../models/addresses.dart';
import '../models/byte_size.dart';
import '../models/podcast_episode.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'common.dart';
import 'episode_row.dart';
import 'formatting.dart';
import 'motion.dart';
import 'podcast/episode_tile.dart';
import 'swipe_to_remove.dart';

/// Every episode on the phone and every download, to free up space:
/// design/podkast/feature/storage.md.
class StorageScreen extends ConsumerStatefulWidget {
  const StorageScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const StorageScreen());

  @override
  ConsumerState<StorageScreen> createState() => _StorageScreenState();
}

/// A download: its state, and the size or the progress.
class _DownloadRow extends StatelessWidget {
  const _DownloadRow({
    required this.info,
    this.onLongPress,
    this.onTap,
    this.selected = false,
  });

  final DownloadInfo info;
  final VoidCallback? onLongPress;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => EpisodeRow(
    badge: DownloadBadge(download: info),
    detail: switch (info.status) {
      DownloadStatus.done => formatBytes(info.totalBytes ?? info.receivedBytes),
      DownloadStatus.downloading => switch (info.progress) {
        final p? => 'Downloading · ${(p * 100).round()} %',
        null => 'Downloading',
      },
      DownloadStatus.failed => 'Download failed',
    },
    item: info.item,
    onLongPress: onLongPress,
    onTap: onTap,
    selected: selected,
    trailing: selected ? const Icon(Icons.check_circle) : null,
  );
}

class _StorageScreenState extends ConsumerState<StorageScreen> {
  /// "By podcast"; at each opening, the newest first.
  var _byPodcast = false;

  /// The selected rows; null when not selecting.
  Set<EpisodeKey>? _selection;

  @override
  Widget build(BuildContext context) {
    final downloads = ref.watch(downloadsProvider);
    final DownloadList(all: newest, :bytesOnDisk) = ref.watch(
      downloadListProvider,
    );
    final items = _byPodcast
        ? byPodcast(
            newest,
            ref.watch(libraryPositionsProvider),
            ref.read(localLibraryProvider),
          )
        : newest;
    final selection = _selectionIn(items);
    // No compact player, as in the settings it comes from.
    return PopScope(
      // Back ends selecting first.
      canPop: selection == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _selection = null);
      },
      child: Scaffold(
        appBar: SwitchingAppBar(
          child: selection == null
              ? AppBar(
                  actions: [
                    IconButton(
                      icon: Icon(
                        _byPodcast ? Icons.schedule : Icons.sort_by_alpha,
                      ),
                      onPressed: () => setState(() => _byPodcast = !_byPodcast),
                      tooltip: _byPodcast ? 'Newest first' : 'By podcast',
                    ),
                  ],
                  key: const ValueKey('storage-bar'),
                  title: const Text('Storage'),
                )
              : AppBar(
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteSelected(downloads, items),
                      tooltip: 'Delete from phone',
                    ),
                  ],
                  key: const ValueKey('storage-selection-bar'),
                  leading: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _selection = null),
                    tooltip: 'End selection',
                  ),
                  title: Text('${selection.length} selected'),
                ),
        ),
        body: items.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Nothing on this phone.\n\nDownload episodes from a '
                    'podcast’s menu (⋮), or select them with a long press.',
                    textAlign: .center,
                  ),
                ),
              )
            : ListView.builder(
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return SectionHeading(
                      '${formatEpisodeCount(items.length)} · '
                      '${formatBytes(bytesOnDisk)} on this phone',
                      action: TextLink(
                        'Delete all',
                        brand: true,
                        onPressed: () =>
                            _confirmDelete(downloads, items, all: true),
                      ),
                    );
                  }
                  final info = items[index - 1];
                  final key = info.item.key;
                  final row = _DownloadRow(
                    info: info,
                    onLongPress: () => _toggle(items, key),
                    // A tap does nothing outside a selection: the list does
                    // not play.
                    onTap: selection == null ? null : () => _toggle(items, key),
                    selected: selection?.contains(key) ?? false,
                  );
                  final separated = Column(
                    mainAxisSize: .min,
                    children: [
                      row,
                      // Same separators as the episode lists.
                      if (index < items.length) const ListDivider(),
                    ],
                  );
                  if (selection != null) {
                    return KeyedSubtree(key: ValueKey(key), child: separated);
                  }
                  return SwipeToRemove(
                    key: ValueKey(key),
                    label: 'Delete from phone',
                    // No ref: the page may be closed.
                    onRemove: () => downloads.delete(info.item),
                    child: separated,
                  );
                },
                itemCount: items.length + 1,
              ),
      ),
    );
  }

  /// Asks, then deletes [items]: all, or the selected ones.
  Future<void> _confirmDelete(
    DownloadManager downloads,
    List<DownloadInfo> items, {
    required bool all,
  }) async {
    final bytes = items
        .where((d) => d.isDone)
        .fold(
          ByteSize.zero,
          (sum, d) => sum + (d.totalBytes ?? d.receivedBytes),
        );
    final confirmed = await confirm(
      context,
      action: all ? 'Delete all' : 'Delete',
      text:
          '${formatEpisodeCount(items.length)}, ${formatBytes(bytes)}. Their '
          'files go from this phone.',
      title: all ? 'Delete all from this phone?' : 'Delete from this phone?',
    );
    if (!confirmed) return;
    if (mounted) setState(() => _selection = null);
    await downloads.deleteAll([for (final DownloadInfo(:item) in items) item]);
  }

  Future<void> _deleteSelected(
    DownloadManager downloads,
    List<DownloadInfo> items,
  ) {
    final selected = _selection ?? const {};
    return _confirmDelete(downloads, [
      for (final info in items)
        if (selected.contains(info.item.key)) info,
    ], all: false);
  }

  /// The selection without the rows that left [items]: a download that ends
  /// becomes a file of the folder, with its own key. Null when nothing is left.
  Set<EpisodeKey>? _selectionIn(List<DownloadInfo> items) {
    final selection = _selection;
    if (selection == null) return null;
    final shown = {
      for (final info in items)
        if (selection.contains(info.item.key)) info.item.key,
    };
    return shown.isEmpty ? null : shown;
  }

  /// Selects or unselects the row of [key]; the first starts a selection,
  /// the last ends it.
  void _toggle(List<DownloadInfo> items, EpisodeKey key) => setState(() {
    final selection = {...?_selectionIn(items)};
    if (!selection.remove(key)) selection.add(key);
    _selection = selection.isEmpty ? null : selection;
  });
}

/// [items] with the podcasts in the order of the grid ([positions]), the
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
    // A folder linked to a feed that is not in the grid has its own tile.
    return positions[linked] ?? positions[feed] ?? positions.length;
  }

  final indexed = [
    for (final (i, info) in items.indexed)
      (i: i, info: info, place: placeOf(info)),
  ];
  indexed.sort(
    (a, b) => switch (a.place.compareTo(b.place)) {
      0 => switch (a.info.item.podcast.title.toLowerCase().compareTo(
        b.info.item.podcast.title.toLowerCase(),
      )) {
        0 => a.i.compareTo(b.i),
        final order => order,
      },
      final order => order,
    },
  );
  return [for (final entry in indexed) entry.info];
}
