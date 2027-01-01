/// The bar of a list of episodes while some are selected: see
/// [EpisodeSelectionBar].
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/messages.dart';

import '../../models/podcast_episode.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../delete_episode.dart';
import '../row_selection.dart';
import '../selection_bar.dart';
import '../texts.dart';
import 'download_episodes.dart';

typedef _Action = Future<String> Function({
  required BuildContext context,
  required List<PodcastEpisode> items,
  required WidgetRef ref,
});

/// The actions on the selected episodes, of one podcast or of many. Past
/// [askAbove] episodes, they ask first. A delete does not: it has an undo.
class EpisodeSelectionBar extends ConsumerWidget implements PreferredSizeWidget {
  const EpisodeSelectionBar({
    super.key,
    required this.listed,
    required this.onEnd,
    required this.selection,
  });

  /// Selections larger than this ask first.
  static const askAbove = 9;

  /// The episodes of the list: actions go through the selection in this
  /// order.
  final List<PodcastEpisode> listed;

  final VoidCallback onEnd;
  final RowSelection<EpisodeKey> selection;

  @override
  Size get preferredSize {
    return const Size.fromHeight(kToolbarHeight);
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final selected = [
      for (final item in listed)
        if (selection.contains(item.key)) item,
    ];
    final deletable = [
      for (final item in selected)
        if (ref.watch(downloadInfoProvider(item)) case final info? when !info.isProtected) item,
    ];
    Future<void> run(
      _What what, {
      required _Action action,
    }) {
      return _run(
        action: action,
        context: context,
        items: selected,
        ref: ref,
        what: what,
      );
    }

    return SelectionBar(
      actions: [
        // The files of a folder are on the phone.
        if (!listed.every((item) => item.podcast.feedUrl.isFolder))
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () => run(.download, action: _download),
            tooltip: context.texts.download,
          ),
        IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: deletable.isEmpty
              ? null
              : () {
                  unawaited(
                    deleteWithUndo(
                      deletable,
                      downloads: ref.read(downloadsProvider),
                      messenger: ScaffoldMessenger.of(context),
                      texts: context.texts,
                    ),
                  );
                  onEnd();
                },
          tooltip: context.texts.deleteFromPhone,
        ),
        IconButton(
          icon: const Icon(Icons.done_all),
          onPressed: () => run(.markPlayed, action: _markPlayed),
          tooltip: context.texts.markAsPlayed,
        ),
        IconButton(
          icon: const Icon(Icons.remove_done),
          onPressed: () => run(.markUnplayed, action: _markUnplayed),
          tooltip: context.texts.markAsUnplayed,
        ),
      ],
      count: selection.count,
      onEnd: onEnd,
    );
  }

  Future<String> _download({
    required BuildContext context,
    required List<PodcastEpisode> items,
    required WidgetRef ref,
  }) async {
    final texts = context.texts;
    final started = await downloadEpisodes(
      context: context,
      items: items,
      ref: ref,
    );
    return started == 0 ? texts.nothingToDownload : texts.episodesDownloading(count: started);
  }

  Future<String> _markPlayed({
    required BuildContext context,
    required List<PodcastEpisode> items,
    required WidgetRef ref,
  }) async {
    final texts = context.texts;
    final playback = ref.read(playbackProvider);
    final inPlayer = playback.nowPlaying.value;
    // All at once: hundreds one by one kept the app busy for long.
    await ref.read(historyProvider).markAllPlayed(items.where((item) => item != inPlayer));
    // The episode in the player leaves it.
    if (inPlayer != null && items.contains(inPlayer)) {
      await playback.markPlayed(inPlayer);
    }
    return texts.episodesPlayed(count: items.length);
  }

  Future<String> _markUnplayed({
    required BuildContext context,
    required List<PodcastEpisode> items,
    required WidgetRef ref,
  }) async {
    final texts = context.texts;
    await ref.read(historyProvider).markAllUnplayed(items);
    return texts.episodesUnplayed(count: items.length);
  }

  /// Runs [action] ([what] it does, for the question) on [items], then ends
  /// selecting and says what was done.
  Future<void> _run({
    required _Action action,
    required BuildContext context,
    required List<PodcastEpisode> items,
    required WidgetRef ref,
    required _What what,
  }) async {
    final texts = context.texts;
    if (items.length > askAbove &&
        !await confirm(
          context,
          action: what.label(texts),
          icon: Icons.checklist,
          text: texts.selectionApplies,
          title: what.question(count: items.length, texts: texts),
        )) {
      return; // Declined: the selection stays, to change it.
    }
    if (!context.mounted) return;
    final message = await action(context: context, items: items, ref: ref);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    onEnd();
    messenger.sayNow(message);
  }
}

/// What an action does to the selected episodes, in the question before it.
enum _What {
  download,
  markPlayed,
  markUnplayed;

  String label(PodkastTexts texts) {
    return switch (this) {
      download => texts.download,
      markPlayed => texts.markAsPlayed,
      markUnplayed => texts.markAsUnplayed,
    };
  }

  String question({
    required int count,
    required PodkastTexts texts,
  }) {
    return switch (this) {
      download => texts.episodesDownloadQuestion(count: count),
      markPlayed => texts.episodesPlayedQuestion(count: count),
      markUnplayed => texts.episodesUnplayedQuestion(count: count),
    };
  }
}
