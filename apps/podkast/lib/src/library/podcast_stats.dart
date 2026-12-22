/// A podcast's listening summary, as numbers: see [PodcastStats].
library;

import 'package:flutter/foundation.dart';

/// What a tile tells: episodes started, episodes not finished, and new ones.
/// A new one arrived since the page was last open, and is not started.
typedef ListeningCounts = ({int started, int unplayed, int fresh});

/// Counts over a podcast's episodes and its history. The database computes
/// them (`StoredFeeds.watchStats`).
@immutable
class PodcastStats {
  const PodcastStats({
    required this.cadence,
    required this.firstPublished,
    required this.left,
    required this.leftIsPartial,
    required this.played,
    required this.started,
    required this.total,
  });

  /// Typical time between two episodes, when there are enough dates.
  final Duration? cadence;

  final DateTime? firstPublished;

  /// Listening time left over the unplayed episodes.
  final Duration left;

  /// Some episodes have no known duration: [left] is a lower bound.
  final bool leftIsPartial;

  final int played;

  /// Started, not finished.
  final int started;

  final int total;

  @override
  int get hashCode => Object.hash(
    total,
    played,
    started,
    left,
    leftIsPartial,
    cadence,
    firstPublished,
  );

  int get unplayed => total - played;

  @override
  String toString() =>
      'PodcastStats($played/$total played, $started started, $left left'
      '${leftIsPartial ? '+' : ''}, every $cadence, '
      'since $firstPublished)';

  @override
  bool operator ==(Object other) =>
      other is PodcastStats &&
      other.total == total &&
      other.played == played &&
      other.started == started &&
      other.left == left &&
      other.leftIsPartial == leftIsPartial &&
      other.cadence == cadence &&
      other.firstPublished == firstPublished;
}
