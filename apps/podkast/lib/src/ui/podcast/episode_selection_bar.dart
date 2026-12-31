/// The bar of a podcast's page while episodes are selected: see
/// [EpisodeSelectionBar].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/messages.dart';

import '../../models/episode.dart';
import '../../models/podcast.dart';
import '../../models/podcast_episode.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../row_selection.dart';
import '../selection_bar.dart';
import '../texts.dart';
import 'download_episodes.dart';

typedef _Action = Future<String> Function(
  BuildContext context,
  WidgetRef ref,
  List<Episode> episodes,
);

/// The actions on the selected episodes. An action ends selecting ([onDone]);
/// past [askAbove] episodes, it asks first.
class EpisodeSelectionBar extends ConsumerWidget implements PreferredSizeWidget {
  const EpisodeSelectionBar({
    super.key,
    required this.inOrder,
    required this.onDone,
    required this.podcast,
    required this.selection,
  });

  /// Selections larger than this ask first.
  static const askAbove = 9;

  /// The episodes as listed: actions go through the selection in this
  /// order.
  final List<Episode> inOrder;

  final VoidCallback onDone;
  final Podcast podcast;
  final RowSelection<Episode> selection;

  @override
  Size get preferredSize {
    return const Size.fromHeight(kToolbarHeight);
  }

  static Future<bool> _confirm(
    BuildContext context,
    _What what,
    int count,
  ) {
    return confirm(
      context,
      action: what.label(context.texts),
      icon: Icons.checklist,
      text: what == .delete ? context.texts.filesGo : context.texts.selectionApplies,
      title: what.question(context.texts, count),
    );
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final local = podcast.feedUrl.isFolder;
    final selected = [
      for (final e in inOrder)
        if (selection.contains(e)) e,
    ];
    final deletable = [
      for (final episode in selected)
        if (ref.watch(
              downloadInfoProvider(
                PodcastEpisode(podcast, episode),
              ),
            )
            case final info? when !info.isProtected)
          episode,
    ];
    Future<void> run(
      _What what,
      _Action action,
    ) {
      return _run(
        action: action,
        ask: false,
        context: context,
        episodes: selected,
        ref: ref,
        what: what,
      );
    }

    return SelectionBar(
      actions: [
        if (!local)
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => run(.download, _download),
            tooltip: context.texts.download,
          ),
        IconButton(
          icon: const Icon(Icons.delete_outline),
          // It deletes files: it always asks first.
          onPressed: deletable.isEmpty
              ? null
              : () => _run(
                  action: _delete,
                  ask: true,
                  context: context,
                  episodes: deletable,
                  ref: ref,
                  what: .delete,
                ),
          tooltip: context.texts.deleteFromPhone,
        ),
        IconButton(
          icon: const Icon(Icons.done_all),
          onPressed: () => run(.markPlayed, _markPlayed),
          tooltip: context.texts.markAsPlayed,
        ),
        IconButton(
          icon: const Icon(Icons.remove_done),
          onPressed: () => run(.markUnplayed, _markUnplayed),
          tooltip: context.texts.markAsUnplayed,
        ),
      ],
      count: selection.count,
      onEnd: onDone,
    );
  }

  Future<String> _delete(
    BuildContext context,
    WidgetRef ref,
    List<Episode> episodes,
  ) async {
    final texts = context.texts;
    final downloads = ref.read(downloadsProvider);
    final items = [
      for (final episode in episodes)
        if (PodcastEpisode(podcast, episode) case final item when !(downloads.infoFor(item)?.isProtected ?? true)) item,
    ];
    if (items.isEmpty) return texts.nothingToDelete;
    final left = await downloads.deleteAll(items);
    if (left > 0) return texts.episodesNotDeleted(count: left);
    return texts.episodesDeleted(count: items.length);
  }

  Future<String> _download(
    BuildContext context,
    WidgetRef ref,
    List<Episode> episodes,
  ) async {
    final texts = context.texts;
    final started = await downloadEpisodes(
      context: context,
      episodes: episodes,
      podcast: podcast,
      ref: ref,
    );
    return started == 0 ? texts.nothingToDownload : texts.episodesDownloading(count: started);
  }

  Future<String> _markPlayed(
    BuildContext context,
    WidgetRef ref,
    List<Episode> episodes,
  ) async {
    final texts = context.texts;
    final playback = ref.read(playbackProvider);
    final inPlayer = playback.nowPlaying.value;
    bool playing(Episode e) {
      return inPlayer == PodcastEpisode(podcast, e);
    }

    // All at once: hundreds one by one kept the app busy for long.
    await ref
        .read(historyProvider)
        .markAllPlayed(
          podcast,
          episodes.where((e) => !playing(e)),
        );
    // The episode in the player leaves it.
    if (inPlayer != null && episodes.any(playing)) {
      await playback.markPlayed(inPlayer);
    }
    return texts.episodesPlayed(count: episodes.length);
  }

  Future<String> _markUnplayed(
    BuildContext context,
    WidgetRef ref,
    List<Episode> episodes,
  ) async {
    final texts = context.texts;
    await ref.read(historyProvider).markAllUnplayed(podcast, episodes);
    return texts.episodesUnplayed(count: episodes.length);
  }

  /// Runs [action] ([what] it does, for the question) on [episodes], then ends
  /// selecting and says what was done. With [ask], it asks first for any count.
  Future<void> _run({
    required _Action action,
    required bool ask,
    required BuildContext context,
    required List<Episode> episodes,
    required WidgetRef ref,
    required _What what,
  }) async {
    if ((ask || episodes.length > askAbove) && !await _confirm(context, what, episodes.length)) {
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

/// What an action does to the selected episodes, in the question before it.
enum _What {
  delete,
  download,
  markPlayed,
  markUnplayed;

  String label(PodkastTexts texts) {
    return switch (this) {
      delete => texts.delete,
      download => texts.download,
      markPlayed => texts.markAsPlayed,
      markUnplayed => texts.markAsUnplayed,
    };
  }

  String question(
    PodkastTexts texts,
    int count,
  ) {
    return switch (this) {
      delete => texts.episodesDeleteQuestion(count: count),
      download => texts.episodesDownloadQuestion(count: count),
      markPlayed => texts.episodesPlayedQuestion(count: count),
      markUnplayed => texts.episodesUnplayedQuestion(count: count),
    };
  }
}
