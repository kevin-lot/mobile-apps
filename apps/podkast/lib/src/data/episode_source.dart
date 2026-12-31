/// Where a podcast's page gets its episodes from.
library;

import 'package:shared_result/result.dart';

import '../library/podcast_stats.dart';
import '../local/folder_failure.dart';
import '../models/podcast.dart';
import 'rss_feed.dart';
import 'source_failure.dart';

/// Why the episodes of a podcast are not read again.
sealed class RefreshFailure implements Failure {
  const RefreshFailure();

  @override
  String toString() {
    return message;
  }
}

/// The episodes of a podcast, now and as they change: a stored online feed or
/// a folder on the device.
abstract interface class EpisodeSource {
  /// Reads the episodes again. Without [force], only when what's known is
  /// stale. After a failure (e.g. offline), what's known stays.
  Future<Result<void, RefreshFailure>> refresh(
    Podcast podcast, {
    bool force = false,
  });

  /// The podcast and its episodes, newest first, then again on every
  /// change. Null while nothing is known yet (never read).
  Stream<PodcastFeed?> watch(Podcast podcast);

  /// The listening summary of the podcast, then again on every change
  /// (episodes, progress, downloads).
  Stream<PodcastStats> watchStats(Podcast podcast);
}

final class FeedNotRead extends RefreshFailure {
  const FeedNotRead(this.cause);

  final SourceFailure cause;

  @override
  String get message {
    return cause.message;
  }
}

final class FolderNotRead extends RefreshFailure {
  const FolderNotRead(this.cause);

  final FolderFailure cause;

  @override
  String get message {
    return cause.message;
  }
}
