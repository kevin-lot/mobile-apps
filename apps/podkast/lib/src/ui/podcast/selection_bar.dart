/// The bar of a podcast's page while episodes are selected: see
/// [SelectionBar].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/episode.dart';
import '../../models/podcast.dart';
import '../../models/podcast_episode.dart';
import '../../providers/services.dart';
import '../messages.dart';
import 'download_episodes.dart';

typedef _Action = Future<String> Function(
  BuildContext context,
  WidgetRef ref,
  List<Episode> episodes,
);

/// The count, a cross, and the actions on the selection. An action ends
/// selecting ([onDone]); past [askAbove] episodes, it asks first.
class SelectionBar extends ConsumerWidget implements PreferredSizeWidget {
  const SelectionBar({
    super.key,
    required this.inOrder,
    required this.onDone,
    required this.podcast,
    required this.selected,
  });

  /// Selections larger than this ask first.
  static const askAbove = 9;

  /// The episodes as listed: actions go through the selection in this
  /// order.
  final List<Episode> inOrder;

  final VoidCallback onDone;
  final Podcast podcast;
  final Set<Episode> selected;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  static Future<bool> _confirm(
    BuildContext context,
    String what,
    int count,
  ) async =>
      await showDialog<bool>(
        builder: (context) => AlertDialog(
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(what),
            ),
          ],
          content: Text(
            what == 'Delete'
                ? 'Their files go from the phone.'
                : 'This applies to every selected episode.',
          ),
          icon: const Icon(Icons.checklist),
          title: Text('$what ${_count(count)}?'),
        ),
        context: context,
      ) ??
      false;

  static String _count(int episodes) =>
      episodes == 1 ? '1 episode' : '$episodes episodes';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final local = podcast.feedUrl.isScheme('file');
    Future<void> run(String what, _Action action, {bool ask = false}) =>
        _run(context, ref, what, action, ask: ask);
    return AppBar(
      actions: [
        if (!local)
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => run('Download', _download),
            tooltip: 'Download',
          ),
        IconButton(
          icon: const Icon(Icons.delete_outline),
          // It deletes files: it always asks first.
          onPressed: () => run('Delete', _delete, ask: true),
          tooltip: 'Delete from phone',
        ),
        IconButton(
          icon: const Icon(Icons.done_all),
          onPressed: () => run('Mark as played', _markPlayed),
          tooltip: 'Mark as played',
        ),
        IconButton(
          icon: const Icon(Icons.remove_done),
          onPressed: () => run('Mark as unplayed', _markUnplayed),
          tooltip: 'Mark as unplayed',
        ),
      ],
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: onDone,
        tooltip: 'End selection',
      ),
      title: Text('${selected.length} selected'),
    );
  }

  Future<String> _delete(
    BuildContext context,
    WidgetRef ref,
    List<Episode> episodes,
  ) async {
    final downloads = ref.read(downloadsProvider);
    final items = [
      for (final episode in episodes)
        if (PodcastEpisode(podcast, episode) case final item
            when downloads.infoFor(item) != null)
          item,
    ];
    if (items.isEmpty) return 'Nothing to delete';
    await downloads.deleteAll(items);
    return '${_count(items.length)} deleted';
  }

  Future<String> _download(
    BuildContext context,
    WidgetRef ref,
    List<Episode> episodes,
  ) async {
    final started = await downloadEpisodes(context, ref, podcast, episodes);
    return started == 0
        ? 'Nothing to download'
        : 'Downloading ${_count(started)}';
  }

  Future<String> _markPlayed(
    BuildContext context,
    WidgetRef ref,
    List<Episode> episodes,
  ) async {
    final playback = ref.read(playbackProvider);
    final inPlayer = playback.nowPlaying.value;
    bool playing(Episode e) => inPlayer == PodcastEpisode(podcast, e);
    // All at once: hundreds one by one kept the app busy for long.
    await ref
        .read(historyProvider)
        .markAllPlayed(podcast, episodes.where((e) => !playing(e)));
    // The episode in the player leaves it.
    if (episodes.any(playing)) {
      await playback.markPlayed(inPlayer!);
    }
    return '${_count(episodes.length)} marked as played';
  }

  Future<String> _markUnplayed(
    BuildContext context,
    WidgetRef ref,
    List<Episode> episodes,
  ) async {
    await ref.read(historyProvider).markAllUnplayed(podcast, episodes);
    return '${_count(episodes.length)} marked as unplayed';
  }

  /// Runs [action] ([what] it does, for the question), then ends selecting
  /// and says what was done. With [ask], it asks first for any count.
  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    String what,
    _Action action, {
    required bool ask,
  }) async {
    final episodes = [
      for (final e in inOrder)
        if (selected.contains(e)) e,
    ];
    if ((ask || episodes.length > askAbove) &&
        !await _confirm(context, what, episodes.length)) {
      return; // Declined: the selection stays, to change it.
    }
    if (!context.mounted) return;
    final message = await action(context, ref, episodes);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    onDone();
    messenger.sayNow(message);
  }
}
