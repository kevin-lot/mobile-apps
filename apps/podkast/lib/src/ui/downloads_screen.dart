import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/text_link.dart';

import '../db/database.dart' show DownloadStatus;
import '../library/downloads.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'common.dart';
import 'episode_row.dart';
import 'formatting.dart';
import 'podcast/episode_tile.dart';
import 'swipe_to_remove.dart';

String _episodes(int n) => n == 1 ? '1 episode' : '$n episodes';

/// Every downloaded episode in one place, to free up space: a swipe deletes
/// one. design/podkast/feature/downloads-list.md.
class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const DownloadsScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(downloadsProvider);
    final (all: items, :bytesOnDisk) = ref.watch(downloadListProvider);
    // No compact player, as in the settings it comes from.
    return Scaffold(
      appBar: AppBar(title: const Text('Downloads')),
      body: items.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No downloads.\n\nDownload episodes from a subscribed '
                  'podcast’s menu (⋮) to listen without network.',
                  textAlign: .center,
                ),
              ),
            )
          : ListView.builder(
              itemBuilder: (context, index) {
                if (index == 0) {
                  return SectionHeading(
                    '${_episodes(items.length)} · '
                    '${formatBytes(bytesOnDisk)} on this device',
                    action: TextLink(
                      'Delete all',
                      destructive: true,
                      onPressed: () => _deleteAll(context, downloads),
                    ),
                  );
                }
                final info = items[index - 1];
                return SwipeToRemove(
                  key: ValueKey(info.item.key),
                  label: 'Delete download',
                  // No ref: the page may be closed.
                  onRemove: () => downloads.delete(info.item),
                  child: Column(
                    mainAxisSize: .min,
                    children: [
                      _DownloadRow(info: info),
                      // Same separators as the episode lists.
                      if (index < items.length) const ListDivider(),
                    ],
                  ),
                );
              },
              itemCount: items.length + 1,
            ),
    );
  }

  Future<void> _deleteAll(
    BuildContext context,
    DownloadManager downloads,
  ) async {
    final items = downloads.all;
    final confirmed = await showDialog<bool>(
      builder: (context) => AlertDialog(
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete all'),
          ),
        ],
        content: Text(
          '${_episodes(items.length)}, '
          '${formatBytes(downloads.totalBytesOnDisk)}.',
        ),
        title: const Text('Delete all downloads?'),
      ),
      context: context,
    );
    if (confirmed != true) return;
    for (final DownloadInfo(:item) in items) {
      await downloads.delete(item);
    }
  }
}

/// A download: its state, and the size or the progress. A tap does nothing:
/// the list does not play.
class _DownloadRow extends StatelessWidget {
  const _DownloadRow({required this.info});

  final DownloadInfo info;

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
  );
}
