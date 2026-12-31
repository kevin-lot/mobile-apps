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
            _item(
              _EpisodeAction.removeFromQueue,
              Icons.playlist_remove,
              context.texts.removeFromQueue,
            ),
          if (!queued && playback.nowPlaying.value != item)
            _item(
              _EpisodeAction.playNext,
              Icons.playlist_play,
              context.texts.playNext,
            ),
          (playback.history.progressOf(item)?.isFinished ?? false)
              ? _item(
                  _EpisodeAction.markUnplayed,
                  Icons.remove_done,
                  context.texts.markAsUnplayed,
                )
              : _item(
                  _EpisodeAction.markPlayed,
                  Icons.done_all,
                  context.texts.markAsPlayed,
                ),
          if (download case final info? when info.isDone && !info.isProtected)
            _item(
              _EpisodeAction.delete,
              Icons.delete_outline,
              context.texts.deleteFromPhone,
            ),
          // A file of the folder has no download: it is on the phone.
          if (canDownload)
            ?switch (download?.status) {
              DownloadStatus.done => null,
              DownloadStatus.downloading => _item(
                _EpisodeAction.cancelDownload,
                Icons.cancel_outlined,
                context.texts.cancelDownload,
              ),
              DownloadStatus.failed => _item(
                _EpisodeAction.download,
                Icons.refresh,
                context.texts.retryDownload,
              ),
              null => _item(
                _EpisodeAction.download,
                Icons.download,
                context.texts.download,
              ),
            },
        ];
      },
      onSelected: (action) => switch (action) {
        _EpisodeAction.cancelDownload => downloads.cancel(item),
        _EpisodeAction.delete => deleteWithUndo(
          item,
          downloads: downloads,
          messenger: ScaffoldMessenger.of(context),
          texts: context.texts,
        ),
        // The same path as downloading a selection: space checked first.
        _EpisodeAction.download => downloadEpisodes(
          context: context,
          episodes: [item.episode],
          podcast: item.podcast,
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

PopupMenuItem<_EpisodeAction> _item(
  _EpisodeAction action,
  IconData icon,
  String label,
) {
  return PopupMenuItem(
    value: action,
    child: ListTile(leading: Icon(icon), title: Text(label)),
  );
}
