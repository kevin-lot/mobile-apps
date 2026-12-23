import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/feed_refresher.dart';
import 'package:podkast/src/library/feed_repository.dart';
import 'package:podkast/src/library/subscriptions.dart';

import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('refreshes the subscriptions older than 6 hours', () async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    var now = DateTime.utc(2026, 11, 26, 9);
    final network = FakeFeedFetcher();
    final subscriptions = SubscriptionStore(db);
    await subscriptions.subscribe(dartPodcast);
    final refresher = FeedRefresher(
      feeds: FeedRepository(clock: () => now, db: db, fetcher: network),
      subscriptions: subscriptions,
    );

    await refresher.refreshNow();
    expect(network.requests, hasLength(1));

    now = now.add(const Duration(hours: 5));
    await refresher.refreshNow();
    expect(network.requests, hasLength(1));

    now = now.add(const Duration(hours: 2));
    await refresher.refreshNow();
    expect(network.requests, hasLength(2));
  });
}
