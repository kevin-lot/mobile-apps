/// Before downloading episodes: their size against the room left. See
/// [DownloadPlan].
library;

import '../models/byte_size.dart';
import '../models/episode.dart';

/// Episodes to download, their size, and whether to ask first. Ask when they
/// leave less than [reserve] free, or do not fit.
class DownloadPlan {
  DownloadPlan(
    this.episodes, {
    required this.freeBytes,
  }) : bytes = episodes.fold(
         ByteSize.zero,
         (sum, e) => sum + estimatedBytes(e),
       );

  /// Room to keep free for the phone itself.
  static final reserve = ByteSize(1024 * 1024 * 1024);

  /// Estimated total, see [estimatedBytes].
  final ByteSize bytes;

  final List<Episode> episodes;

  /// Free on the device, null when unknown (then nothing is asked).
  final ByteSize? freeBytes;

  /// Fits in the free space, reserve aside.
  bool get fits {
    return switch (freeBytes) {
      null => true,
      final free => !(bytes > free),
    };
  }

  /// Leaves less than [reserve] free.
  bool get needsConfirmation {
    return switch (freeBytes) {
      null => false,
      final free => bytes + reserve > free,
    };
  }

  /// Without a size in the feed: from the duration at 128 kbit/s, or 50 MB.
  /// Most podcasts have 64 to 128 kbit/s.
  static ByteSize estimatedBytes(Episode episode) {
    if (episode.sizeInBytes case final size? when size > ByteSize.zero) {
      return size;
    }
    if (episode.duration case final duration?) {
      return ByteSize(duration.inSeconds * 128000 ~/ 8);
    }
    return ByteSize(50 * 1000 * 1000);
  }
}
