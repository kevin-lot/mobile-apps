/// Before downloading episodes: their size against the room left. See
/// [DownloadPlan].
library;

import '../models/episode.dart';

/// Episodes to download, their size, and whether to ask first. Ask when they
/// leave less than [reserve] free, or do not fit.
class DownloadPlan {
  DownloadPlan(this.episodes, {required this.freeBytes})
    : bytes = episodes.fold(0, (sum, e) => sum + estimatedBytes(e));

  /// Room to keep free for the phone itself.
  static const reserve = 1024 * 1024 * 1024;

  /// Estimated total, see [estimatedBytes].
  final int bytes;

  final List<Episode> episodes;

  /// Free on the device, null when unknown (then nothing is asked).
  final int? freeBytes;

  /// Fits in the free space, reserve aside.
  bool get fits => switch (freeBytes) {
    null => true,
    final free => bytes <= free,
  };

  /// Leaves less than [reserve] free.
  bool get needsConfirmation => switch (freeBytes) {
    null => false,
    final free => bytes > free - reserve,
  };

  /// Without a size in the feed: from the duration at 128 kbit/s, or 50 MB.
  /// Most podcasts have 64 to 128 kbit/s.
  static int estimatedBytes(Episode episode) {
    if (episode.sizeInBytes case final size? when size > 0) return size;
    if (episode.duration case final duration?) {
      return duration.inSeconds * 128000 ~/ 8;
    }
    return 50 * 1000 * 1000;
  }
}
