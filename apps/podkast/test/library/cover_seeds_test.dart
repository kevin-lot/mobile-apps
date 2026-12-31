import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/cover_seeds.dart';
import 'package:podkast/src/models/addresses.dart';

import '../support/fake_storage.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final cover = ArtworkUrl(
    Uri.parse(
      'https://example.com/cover.jpg',
    ),
  );

  /// A database with a podcast that has [cover].
  Future<AppDatabase> withPodcast() async {
    final db = memoryDatabase();
    addTearDown(db.close);
    await db
        .into(db.podcasts)
        .insert(
          PodcastsCompanion.insert(
            artworkUrl: Value(cover.toString()),
            feedUrl: 'https://example.com/feed.xml',
            title: 'Show',
          ),
        );
    return db;
  }

  test(
    'a saved colour comes back at the next start',
    () async {
      final db = await withPodcast();

      final seeds = await CoverSeeds.load(db);
      expect(seeds[cover], isNull);
      await seeds.save(cover, const CoverSeed(0xFF336699));
      expect(
        seeds[cover],
        const CoverSeed(0xFF336699),
      );

      expect(
        (await CoverSeeds.load(db))[cover],
        const CoverSeed(0xFF336699),
      );
    },
  );

  test(
    'a new colour for the same cover replaces the old one',
    () async {
      final db = await withPodcast();

      await (await CoverSeeds.load(db)).save(cover, const CoverSeed(0xFF336699));
      await (await CoverSeeds.load(db)).save(cover, const CoverSeed(0xFF993366));

      expect(
        (await CoverSeeds.load(db))[cover],
        const CoverSeed(0xFF993366),
      );
    },
  );

  test(
    'the colour of a cover no podcast has any more goes',
    () async {
      final db = await withPodcast();
      final old = ArtworkUrl(Uri.parse('https://example.com/old.jpg'));
      final seeds = await CoverSeeds.load(db);
      await seeds.save(cover, const CoverSeed(0xFF336699));
      await seeds.save(old, const CoverSeed(0xFF993366));

      final again = await CoverSeeds.load(db);
      expect(
        again[cover],
        const CoverSeed(0xFF336699),
      );
      expect(again[old], isNull);
    },
  );

  test(
    'in memory only: nothing to load',
    () async {
      final seeds = CoverSeeds();
      await seeds.save(cover, const CoverSeed(0xFF336699));
      expect(
        seeds[cover],
        const CoverSeed(0xFF336699),
      );
    },
  );
}
