/// Keeps subscriptions fresh while the app is used: see [FeedRefresher].
library;

import '../shared_run.dart';
import 'feed_repository.dart';
import 'subscriptions.dart';

/// Refreshes the subscriptions older than [FeedRepository.startMaxAge], one
/// run at a time.
class FeedRefresher {
  FeedRefresher({
    required this._feeds,
    required this._subscriptions,
  });

  final _refresh = SharedRun<void>();

  final FeedRepository _feeds;
  final SubscriptionStore _subscriptions;

  /// The run in progress, or a new one.
  Future<void> refreshNow() {
    return _refresh.run(() => _feeds.refreshStale(_subscriptions.podcasts));
  }
}
