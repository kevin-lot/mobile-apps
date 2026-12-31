import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/trending_store.dart';
import 'package:shared_result/testing.dart';

import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late FakeDirectory directory;
  var now = DateTime.utc(2026, 11, 26, 9);

  TrendingStore store() {
    return TrendingStore(
      clock: () => now,
      db: db,
      directory: directory,
    );
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    directory = FakeDirectory();
    now = DateTime.utc(2026, 11, 26, 9);
  });
  tearDown(() => db.close());

  test(
    'nothing before the first fetch, then the list in order',
    () async {
      final trending = store();
      expect(await trending.watch().first, isNull);
      valueOf(await trending.refresh());
      expect(
        (await trending.watch().first)?.map((p) => p.title),
        [
          'Trending Show',
          'Dart Weekly',
        ],
      );
    },
  );

  test(
    'fetched again after an hour, or when forced',
    () async {
      final trending = store();
      valueOf(await trending.refresh());
      now = now.add(const Duration(minutes: 59));
      valueOf(await trending.refresh());
      expect(directory.trendingCalls, 1);
      valueOf(await trending.refresh(force: true));
      expect(directory.trendingCalls, 2);
      now = now.add(const Duration(hours: 1));
      valueOf(await trending.refresh());
      expect(directory.trendingCalls, 3);
    },
  );

  test(
    'an empty answer is told, and takes the place of the list',
    () async {
      expect(
        valueOf(await store().refresh()),
        TrendingAnswer.listed,
      );
      directory = FakeDirectory(trends: const []);
      final trending = store();
      expect(
        valueOf(await trending.refresh()),
        TrendingAnswer.listed,
      );
      expect(
        await trending.watch().first,
        hasLength(2),
      );
      expect(
        valueOf(await trending.refresh(force: true)),
        TrendingAnswer.empty,
      );
      expect(await trending.watch().first, isNull);
    },
  );

  test(
    'offline: throws, and the stored list stays',
    () async {
      final trending = store();
      valueOf(await trending.refresh());
      directory.offline = true;
      expect(
        failureOf(await trending.refresh(force: true)),
        offlineFailure,
      );
      expect(
        await trending.watch().first,
        hasLength(2),
      );
    },
  );
}
