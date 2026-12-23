/// Keeps subscriptions fresh while the app is used: see [FeedRefresher].
library;

import 'feed_repository.dart';
import 'subscriptions.dart';

/// Refreshes the subscriptions older than [FeedRepository.startMaxAge], one
/// run at a time.
class FeedRefresher {
  FeedRefresher({required this._feeds, required this._subscriptions});

  final FeedRepository _feeds;
  Future<void>? _running;
  final SubscriptionStore _subscriptions;

  /// The run in progress, or a new one.
  Future<void> refreshNow() => _running ??= _feeds
      .refreshStale(_subscriptions.podcasts)
      .whenComplete(() {
        _running = null;
      });
}
