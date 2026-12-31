import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../db/database.dart';
import '../models/addresses.dart';
import '../models/podcast.dart';
import 'library_order.dart';
import 'stored_feeds.dart';

/// The subscribed podcasts, in memory and in the database. Reads are
/// synchronous, so tiles and buttons render without a wait.
class SubscriptionStore extends ChangeNotifier {
  SubscriptionStore(
    this._db, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Map<FeedUrl, Podcast> _byFeed = {};

  final DateTime Function() _clock;
  final AppDatabase _db;
  StreamSubscription<List<Podcast>>? _details;

  /// Subscribed podcasts, by title. The library has its own order:
  /// `LibraryOrderStore`.
  List<Podcast> get podcasts {
    return _byFeed.values.toList()..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  }

  static bool _same(
    Podcast a,
    Podcast b,
  ) {
    return a.title == b.title &&
        a.author == b.author &&
        a.artworkUrl == b.artworkUrl &&
        a.id == b.id &&
        a.itunesId == b.itunesId;
  }

  @override
  void dispose() {
    unawaited(_details?.cancel());
    super.dispose();
  }

  bool isSubscribed(FeedUrl feedUrl) {
    return _byFeed.containsKey(feedUrl);
  }

  /// Loads subscriptions and drops feeds nobody follows. Then follows their
  /// [Podcasts] rows, so a new title or artwork shows at once.
  Future<void> load() async {
    final rows = [...(await _subscribed().get()).nonNulls];
    _byFeed
      ..clear()
      ..addEntries(rows.map((p) => MapEntry(p.feedUrl, p)));
    // Feeds only browsed are forgotten at start.
    await StoredFeeds(_db).forgetUnsubscribedFeeds();
    notifyListeners();
    await _details?.cancel();
    _details = _subscribed().watch().map((rows) => [...rows.nonNulls]).listen(_update);
  }

  /// Subscribes to [podcast]: its [Podcasts] row (added, or completed with
  /// what's known here, e.g. ids from a directory), and the subscription.
  Future<void> subscribe(Podcast podcast) async {
    _byFeed.putIfAbsent(podcast.feedUrl, () => podcast);
    notifyListeners();
    await _db.transaction(() async {
      await StoredFeeds(_db).keepPodcast(podcast);
      await _db
          .into(_db.subscriptions)
          .insertOnConflictUpdate(
            SubscriptionsCompanion.insert(
              feedUrl: podcast.feedUrl.toString(),
              subscribedAt: _clock(),
            ),
          );
      await appendToLibrary(_db, podcast.feedUrl);
    });
  }

  /// Unsubscribes. Progress and downloads stay. The feed stays until the next
  /// start, so an open page keeps its episodes.
  Future<void> unsubscribe(FeedUrl feedUrl) async {
    if (_byFeed.remove(feedUrl) == null) return;
    notifyListeners();
    final url = feedUrl.toString();
    await _db.transaction(() async {
      await (_db.delete(_db.subscriptions)..where((s) => s.feedUrl.equals(url))).go();
      await removeFromLibrary(_db, feedUrl);
    });
  }

  /// The subscribed podcasts, from their [Podcasts] rows. Null for a row whose
  /// address is wrong.
  Selectable<Podcast?> _subscribed() {
    return (_db.select(_db.podcasts).join([
      innerJoin(
        _db.subscriptions,
        _db.subscriptions.feedUrl.equalsExp(_db.podcasts.feedUrl),
      ),
    ])).map((row) => StoredFeeds.podcastOf(row.readTable(_db.podcasts)));
  }

  /// New details of subscribed podcasts. Who's subscribed is only changed
  /// by [subscribe] and [unsubscribe]: a late read can't undo them.
  void _update(List<Podcast> rows) {
    var changed = false;
    for (final podcast in rows) {
      final known = _byFeed[podcast.feedUrl];
      if (known == null || _same(known, podcast)) continue;
      _byFeed[podcast.feedUrl] = podcast;
      changed = true;
    }
    if (changed) notifyListeners();
  }
}
