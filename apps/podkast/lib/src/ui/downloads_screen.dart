import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../db/database.dart' show DownloadStatus;
import '../library/downloads.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'artwork.dart';
import 'formatting.dart';
import 'player/player_screen.dart';

String _episodes(int n) => n == 1 ? '1 episode' : '$n episodes';

/// Every downloaded episode in one place, to play or free up space.
class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const DownloadsScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(downloadsProvider);
    final (all: items, :bytesOnDisk) = ref.watch(downloadListProvider);
    // No compact player, as in the settings it comes from: a tap on an
    // episode opens the full player.
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () => _deleteAll(context, downloads),
              child: const Text('Delete all'),
            ),
        ],
        title: const Text('Downloads'),
      ),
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
                  return ListTile(
                    title: Text(
                      '${_episodes(items.length)} · '
                      '${formatBytes(bytesOnDisk)} on this device',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  );
                }
                return _DownloadTile(info: items[index - 1]);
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

class _DownloadTile extends ConsumerWidget {
  const _DownloadTile({required this.info});

  final DownloadInfo info;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(playbackProvider);
    final item = info.item;
    final detail = switch (info.status) {
      DownloadStatus.done => formatBytes(info.totalBytes ?? info.receivedBytes),
      DownloadStatus.downloading => switch (info.progress) {
        final p? => 'Downloading · ${(p * 100).round()} %',
        null => 'Downloading',
      },
      DownloadStatus.failed => 'Download failed',
    };

    return ListTile(
      leading: Artwork(size: 48, url: item.artworkUrl),
      onTap: info.isDone
          ? () {
              playback.playEpisode(item);
              Navigator.of(context).push(PlayerScreen.route(context));
            }
          : null,
      subtitle: Text(
        '${item.podcast.title} · $detail',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: info.status == DownloadStatus.failed
            ? TextStyle(color: Theme.of(context).colorScheme.error)
            : null,
      ),
      title: Text(
        item.episode.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: IconButton(
        icon: Icon(
          info.isDownloading ? Icons.cancel_outlined : Icons.delete_outline,
        ),
        onPressed: () => ref.read(downloadsProvider).delete(item),
        tooltip: info.isDownloading ? 'Cancel download' : 'Delete download',
      ),
    );
  }
}
