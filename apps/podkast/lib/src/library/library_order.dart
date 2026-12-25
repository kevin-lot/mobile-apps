/// The order of the podcasts in the grid of the library: see
/// [LibraryOrderStore].
library;

import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../db/database.dart';
import '../models/addresses.dart';
import '../models/podcast.dart';

/// The place of each podcast in the grid of the library, in memory and in the
/// database. The user moves them; a new podcast goes at the end.
class LibraryOrderStore extends ChangeNotifier {
  LibraryOrderStore(this._db);

  final Map<FeedUrl, int> _positions = {};

  final AppDatabase _db;
  StreamSubscription<List<LibraryOrderRow>>? _rows;

  /// The place of each feed URL, 0 first. A new map after each change.
  Map<FeedUrl, int> get positions => Map.unmodifiable(_positions);

  @override
  void dispose() {
    unawaited(_rows?.cancel());
    super.dispose();
  }

  /// Reads the places, then follows them: a new subscription or folder show
  /// gets its place from the database.
  Future<void> load() async {
    _take(await _db.select(_db.libraryOrder).get());
    await _rows?.cancel();
    _rows = _db.select(_db.libraryOrder).watch().listen(_take);
  }

  /// Moves the podcast at [from] in [shown] to [to]; the others shift. The
  /// podcasts not shown keep their order, after these.
  Future<void> move(List<Podcast> shown, int from, int to) async {
    if (from == to) return;
    final order = [for (final podcast in shown) podcast.feedUrl];
    order.insert(to, order.removeAt(from));
    final others = [
      for (final place in _positions.entries)
        if (!order.contains(place.key)) place,
    ]..sort((a, b) => a.value.compareTo(b.value));
    final urls = [...order, for (final place in others) place.key];
    _positions
      ..clear()
      ..addEntries([for (final (i, url) in urls.indexed) MapEntry(url, i)]);
    notifyListeners();
    await _db.transaction(() async {
      // A place written since the last read (a subscribe) stays, at the end.
      final texts = [for (final url in urls) '$url'];
      final known = texts.toSet();
      final stored = await (_db.select(
        _db.libraryOrder,
      )..orderBy([(o) => OrderingTerm(expression: o.position)])).get();
      final all = [
        ...texts,
        for (final row in stored)
          if (!known.contains(row.feedUrl)) row.feedUrl,
      ];
      await _db.delete(_db.libraryOrder).go();
      await _db.batch(
        (batch) => batch.insertAll(_db.libraryOrder, [
          for (final (i, url) in all.indexed)
            LibraryOrderCompanion.insert(feedUrl: url, position: i),
        ]),
      );
    });
  }

  void _take(List<LibraryOrderRow> rows) {
    final positions = {
      for (final row in rows) ?FeedUrl.tryParse(row.feedUrl): row.position,
    };
    if (mapEquals(positions, _positions)) return;
    _positions
      ..clear()
      ..addAll(positions);
    notifyListeners();
  }
}

/// Puts [feedUrl] at the end of the library, unless it has a place.
Future<void> appendToLibrary(AppDatabase db, FeedUrl feedUrl) =>
    db.customInsert(
      'INSERT OR IGNORE INTO library_order (feed_url, position) '
      'SELECT ?, COALESCE(MAX(position) + 1, 0) FROM library_order',
      updates: {db.libraryOrder},
      variables: [Variable(feedUrl.toString())],
    );

/// [podcasts] in the order of [positions]. A podcast without a place comes
/// after the others, by title.
List<Podcast> inLibraryOrder(
  Iterable<Podcast> podcasts,
  Map<FeedUrl, int> positions,
) {
  int compare(Podcast a, Podcast b) =>
      switch ((positions[a.feedUrl], positions[b.feedUrl])) {
        (final int x, final int y) => x.compareTo(y),
        (int(), null) => -1,
        (null, int()) => 1,
        _ => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      };
  return podcasts.toList()..sort(compare);
}

/// Takes [feedUrl] out of the order: when it comes back, it goes at the end.
Future<void> removeFromLibrary(AppDatabase db, FeedUrl feedUrl) {
  final url = feedUrl.toString();
  return (db.delete(db.libraryOrder)..where((o) => o.feedUrl.equals(url))).go();
}
