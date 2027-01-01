/// Downloading episodes from a podcast page, one or many: see
/// [downloadEpisodes].
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/confirm.dart';

import '../../library/download_plan.dart';
import '../../models/byte_size.dart';
import '../../models/podcast_episode.dart';
import '../../providers/services.dart';
import '../folder_choice.dart';
import '../formatting.dart';
import '../texts.dart';

/// Starts downloading the [items] that are not on the phone; asks for a folder,
/// and when space runs short, first. Returns how many started.
Future<int> downloadEpisodes({
  required BuildContext context,
  required Iterable<PodcastEpisode> items,
  required WidgetRef ref,
}) async {
  final downloads = ref.read(downloadsProvider);
  final storage = ref.read(storageSpaceProvider);
  bool isWanted(PodcastEpisode item) {
    final info = downloads.infoFor(item);
    return !item.episode.audioUrl.isFile && (info == null || !(info.isDone || info.isDownloading));
  }

  final wanted = items.where(isWanted).toList();
  if (wanted.isEmpty) return 0;
  final root = await podcastsFolderOrPick(context, ref);
  if (root == null) return 0;

  final freeBytes = await storage.freeBytes(root);
  final plan = DownloadPlan(
    [for (final PodcastEpisode(:episode) in wanted) episode],
    freeBytes: freeBytes,
  );
  if (freeBytes != null && plan.needsConfirmation) {
    if (!context.mounted) return 0;
    if (!await _confirmLowSpace(context, plan, freeBytes)) return 0;
  }
  for (final item in wanted) {
    // Each completes when its file is there: the badges show progress.
    unawaited(downloads.download(item));
  }
  return wanted.length;
}

Future<bool> _confirmLowSpace(
  BuildContext context,
  DownloadPlan plan,
  ByteSize freeBytes,
) {
  final count = plan.episodes.length;
  final texts = context.texts;
  final size = texts.formatBytes(plan.bytes);
  final free = texts.formatBytes(freeBytes);
  final left = texts.formatBytes(freeBytes.without(plan.bytes));
  return confirm(
    context,
    action: plan.fits ? context.texts.download : context.texts.downloadAnyway,
    icon: Icons.sd_storage_outlined,
    text: plan.fits
        ? texts.spaceLittleText(count: count, left: left, size: size)
        : texts.spaceMissingText(count: count, free: free, size: size),
    title: plan.fits ? context.texts.spaceLittle : context.texts.spaceMissing,
  );
}
