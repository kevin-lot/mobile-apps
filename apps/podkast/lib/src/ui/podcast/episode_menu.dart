/// An episode’s ⋮ menu: queue, played state, download, delete.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../db/database.dart' show DownloadStatus;
import '../../library/downloads.dart';
import '../../models/podcast_episode.dart';
import '../../providers/services.dart';
import '../delete_episode.dart';
import '../queue_flight.dart';
import '../texts.dart';
import 'download_episodes.dart';

/// Queue, download and delete actions for one episode.
class EpisodeMenu extends ConsumerWidget {
  const EpisodeMenu({
    super.key,
    required this.canDownload,
    required this.download,
    required this.item,
  });

  final bool canDownload;
  final DownloadInfo? download;
  final PodcastEpisode item;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final playback = ref.watch(playbackProvider);
    final downloads = ref.watch(downloadsProvider);

    return PopupMenuButton<_EpisodeAction>(
      itemBuilder: (_) {
        // When the menu opens: the queue may have changed since this built.
        final queued = playback.upNext.value.contains(item);
        return [
          // A queued episode is taken out, another is put first.
          // None for the episode in the player: it already plays.
          if (queued)
            PopupMenuItem(
              value: _EpisodeAction.removeFromQueue,
              child: _Line(
                Icons.playlist_remove,
                context.texts.removeFromQueue,
              ),
            ),
          if (!queued && playback.nowPlaying.value != item)
            PopupMenuItem(
              value: _EpisodeAction.playNext,
              child: _Line(
                Icons.playlist_play,
                context.texts.playNext,
              ),
            ),
          (playback.history.progressOf(item)?.isFinished ?? false)
              ? PopupMenuItem(
                  value: _EpisodeAction.markUnplayed,
                  child: _Line(
                    Icons.remove_done,
                    context.texts.markAsUnplayed,
                  ),
                )
              : PopupMenuItem(
                  value: _EpisodeAction.markPlayed,
                  child: _Line(
                    Icons.done_all,
                    context.texts.markAsPlayed,
                  ),
                ),
          if (download case final info? when info.isDone && !info.isProtected)
            PopupMenuItem(
              value: _EpisodeAction.delete,
              child: _Line(
                Icons.delete_outline,
                context.texts.deleteFromPhone,
              ),
            ),
          // A file of the folder has no download: it is on the phone.
          if (canDownload)
            ?switch (download?.status) {
              DownloadStatus.done => null,
              DownloadStatus.downloading => PopupMenuItem(
                value: _EpisodeAction.cancelDownload,
                child: _Line(
                  Icons.cancel_outlined,
                  context.texts.cancelDownload,
                ),
              ),
              DownloadStatus.failed => PopupMenuItem(
                value: _EpisodeAction.download,
                child: _Line(
                  Icons.refresh,
                  context.texts.retryDownload,
                ),
              ),
              null => PopupMenuItem(
                value: _EpisodeAction.download,
                child: _Line(Icons.download, context.texts.download),
              ),
            },
        ];
      },
      onSelected: (action) => switch (action) {
        _EpisodeAction.cancelDownload => downloads.cancel(item),
        _EpisodeAction.delete => deleteWithUndo(
          [item],
          downloads: downloads,
          messenger: ScaffoldMessenger.of(context),
          texts: context.texts,
        ),
        // The same path as downloading a selection: space checked first.
        _EpisodeAction.download => downloadEpisodes(
          context: context,
          items: [item],
          ref: ref,
        ),
        // The episode in the player leaves it.
        _EpisodeAction.markPlayed => playback.markPlayed(item),
        _EpisodeAction.markUnplayed => playback.history.markUnplayed(item),
        // It flies to the compact player: where it went.
        _EpisodeAction.playNext => () {
          flyToPlayer(context, item.artworkUrl);
          return playback.playNext(item);
        }(),
        _EpisodeAction.removeFromQueue => playback.removeFromQueue(playback.upNext.value.indexOf(item)),
      },
      tooltip: context.texts.more,
    );
  }
}

enum _EpisodeAction {
  playNext,
  removeFromQueue,
  markPlayed,
  markUnplayed,
  download,
  cancelDownload,
  delete,
}

/// A line of the menu.
class _Line extends StatelessWidget {
  const _Line(
    this.icon,
    this.label,
  );

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ListTile(leading: Icon(icon), title: Text(label));
  }
}
