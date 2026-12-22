/// Downloading episodes from a podcast page, one or many: see
/// [downloadEpisodes].
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../library/download_plan.dart';
import '../../models/episode.dart';
import '../../models/podcast.dart';
import '../../models/podcast_episode.dart';
import '../../providers/services.dart';
import '../folder_choice.dart';
import '../formatting.dart';

/// Starts downloading [episodes] that are not on the phone; asks for a folder,
/// and when space runs short, first. Returns how many started.
Future<int> downloadEpisodes(
  BuildContext context,
  WidgetRef ref,
  Podcast podcast,
  Iterable<Episode> episodes,
) async {
  final downloads = ref.read(downloadsProvider);
  final storage = ref.read(storageSpaceProvider);
  bool isWanted(Episode episode) {
    final info = downloads.infoFor(PodcastEpisode(podcast, episode));
    return !episode.audioUrl.isScheme('file') &&
        (info == null || !(info.isDone || info.isDownloading));
  }

  final wanted = episodes.where(isWanted).toList();
  if (wanted.isEmpty) return 0;
  final root = await podcastsFolderOrPick(context, ref);
  if (root == null) return 0;

  final plan = DownloadPlan(wanted, freeBytes: await storage.freeBytes(root));
  if (plan.needsConfirmation) {
    if (!context.mounted) return 0;
    final go = await showDialog<bool>(
      builder: (context) => _LowSpaceDialog(plan: plan),
      context: context,
    );
    if (go != true) return 0;
  }
  for (final episode in wanted) {
    // Each completes when its file is there: the badges show progress.
    unawaited(downloads.download(PodcastEpisode(podcast, episode)));
  }
  return wanted.length;
}

class _LowSpaceDialog extends StatelessWidget {
  const _LowSpaceDialog({required this.plan});

  final DownloadPlan plan;

  @override
  Widget build(BuildContext context) {
    final count = plan.episodes.length;
    final what = count == 1 ? 'This episode' : '$count episodes';
    final freeBytes = plan.freeBytes!;
    final size = formatBytes(plan.bytes);
    final free = formatBytes(freeBytes);
    final left = formatBytes((freeBytes - plan.bytes).clamp(0, freeBytes));
    return AlertDialog(
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(plan.fits ? 'Download' : 'Download anyway'),
        ),
      ],
      content: Text(
        plan.fits
            ? '$what: about $size. Only $left would be left on the phone.'
            : '$what: about $size, but only $free is free on the phone.',
      ),
      icon: const Icon(Icons.sd_storage_outlined),
      title: Text(plan.fits ? 'Little space left' : 'Not enough space'),
    );
  }
}
