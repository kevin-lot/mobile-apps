/// Downloading episodes from a podcast page, one or many: see
/// [downloadEpisodes].
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/confirm.dart';

import '../../library/download_plan.dart';
import '../../models/byte_size.dart';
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
    return !episode.audioUrl.isFile &&
        (info == null || !(info.isDone || info.isDownloading));
  }

  final wanted = episodes.where(isWanted).toList();
  if (wanted.isEmpty) return 0;
  final root = await podcastsFolderOrPick(context, ref);
  if (root == null) return 0;

  final freeBytes = await storage.freeBytes(root);
  final plan = DownloadPlan(wanted, freeBytes: freeBytes);
  if (freeBytes != null && plan.needsConfirmation) {
    if (!context.mounted) return 0;
    if (!await _confirmLowSpace(context, plan, freeBytes)) return 0;
  }
  for (final episode in wanted) {
    // Each completes when its file is there: the badges show progress.
    unawaited(downloads.download(PodcastEpisode(podcast, episode)));
  }
  return wanted.length;
}

Future<bool> _confirmLowSpace(
  BuildContext context,
  DownloadPlan plan,
  ByteSize freeBytes,
) {
  final count = plan.episodes.length;
  final what = count == 1 ? 'This episode' : formatEpisodeCount(count);
  final size = formatBytes(plan.bytes);
  final free = formatBytes(freeBytes);
  final left = formatBytes(freeBytes.without(plan.bytes));
  return confirm(
    context,
    action: plan.fits ? 'Download' : 'Download anyway',
    icon: Icons.sd_storage_outlined,
    text: plan.fits
        ? '$what: about $size. Only $left would be left on this phone.'
        : '$what: about $size, but only $free is free on this phone.',
    title: plan.fits ? 'Little space left' : 'Not enough space',
  );
}
