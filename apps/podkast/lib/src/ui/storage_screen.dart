import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/content_message.dart';
import 'package:shared_ui/list_divider.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/swipe_to_remove.dart';
import 'package:shared_ui/text_link.dart';

import '../db/database.dart' show DownloadStatus;
import '../library/downloads.dart';
import '../local/local_library.dart';
import '../models/addresses.dart';
import '../models/byte_size.dart';
import '../models/podcast_episode.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'episode_row.dart';
import 'formatting.dart';
import 'motion.dart';
import 'podcast/episode_tile.dart';
import 'row_selection.dart';
import 'selection_bar.dart';
import 'texts.dart';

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
      DownloadStatus.done => context.texts.formatBytes(
        info.totalBytes ?? info.receivedBytes,
      ),
      DownloadStatus.downloading => switch (info.progress) {
        final p? => context.texts.downloadingPercent(
          percent: (p * 100).round(),
        ),
        null => context.texts.downloading,
      },
      DownloadStatus.failed => context.texts.downloadFailed,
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

  var _selection = const RowSelection<EpisodeKey>();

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
    // A download that ends becomes a file of the folder, with its own key: it
    // leaves the selection. A protected file cannot be selected.
    final deletable = [
      for (final info in items)
        if (!info.isProtected) info,
    ];
    final keys = [for (final info in deletable) info.item.key];
    final selection = _selection.among(keys);
    // No compact player, as in the settings it comes from.
    return PopScope(
      // Back ends selecting first.
      canPop: selection.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _endSelection();
      },
      child: Scaffold(
        appBar: SwitchingAppBar(
          child: selection.isEmpty
              ? AppBar(
                  actions: [
                    IconButton(
                      icon: Icon(
                        _byPodcast ? Icons.schedule : Icons.sort_by_alpha,
                      ),
                      onPressed: () => setState(() => _byPodcast = !_byPodcast),
                      tooltip: _byPodcast
                          ? context.texts.newestFirst
                          : context.texts.byPodcast,
                    ),
                  ],
                  key: const ValueKey('storage-bar'),
                  title: Text(context.texts.storage),
                )
              : SelectionBar(
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _confirmDelete(downloads, [
                        for (final info in deletable)
                          if (selection.contains(info.item.key)) info,
                      ], all: false),
                      tooltip: context.texts.deleteFromPhone,
                    ),
                  ],
                  count: selection.count,
                  key: const ValueKey('storage-selection-bar'),
                  onEnd: _endSelection,
                ),
        ),
        body: items.isEmpty
            ? ContentMessage(
                icon: Icons.smartphone,
                text: context.texts.storageEmpty,
              )
            : ListView.builder(
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return SectionHeading(
                      context.texts.storageUsed(
                        count: items.length,
                        size: context.texts.formatBytes(bytesOnDisk),
                      ),
                      action: deletable.isEmpty
                          ? null
                          : TextLink(
                              context.texts.deleteAll,
                              brand: true,
                              onPressed: () => _confirmDelete(
                                downloads,
                                deletable,
                                all: true,
                              ),
                            ),
                    );
                  }
                  final info = items[index - 1];
                  final key = info.item.key;
                  final row = _DownloadRow(
                    info: info,
                    onLongPress: info.isProtected
                        ? null
                        : () => _toggle(keys, key),
                    // A tap does nothing outside a selection: the list does
                    // not play.
                    onTap: selection.isEmpty || info.isProtected
                        ? null
                        : () => _toggle(keys, key),
                    selected: selection.contains(key),
                  );
                  final separated = Column(
                    mainAxisSize: .min,
                    children: [
                      row,
                      // Same separators as the episode lists.
                      if (index < items.length) const ListDivider(),
                    ],
                  );
                  if (!selection.isEmpty || info.isProtected) {
                    return KeyedSubtree(key: ValueKey(key), child: separated);
                  }
                  return SwipeToRemove(
                    key: ValueKey(key),
                    label: context.texts.deleteFromPhone,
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
      action: all ? context.texts.deleteAll : context.texts.delete,
      text: context.texts.deleteFilesText(
        count: items.length,
        size: context.texts.formatBytes(bytes),
      ),
      title: all
          ? context.texts.deleteAllQuestion
          : context.texts.deleteQuestion,
    );
    if (!confirmed) return;
    if (mounted) _endSelection();
    await downloads.deleteAll([for (final DownloadInfo(:item) in items) item]);
  }

  void _endSelection() => setState(() => _selection = const RowSelection());

  void _toggle(List<EpisodeKey> listed, EpisodeKey key) =>
      setState(() => _selection = _selection.toggled(key, listed: listed));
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
