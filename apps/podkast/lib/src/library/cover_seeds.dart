/// The dominant colour of each cover, kept in the database: see
/// [CoverSeeds].
library;

import '../db/database.dart';
import '../models/addresses.dart';

/// The dominant colour of a cover, from which its page takes all its colours:
/// `0xAARRGGBB`.
extension type const CoverSeed(int value) implements Object {}

/// The dominant colour of each cover read, by artwork URL. Loaded at start,
/// so the tiles have their colours in the first frame.
class CoverSeeds {
  /// In memory only (tests, or before the database is open).
  CoverSeeds() : _db = null, _seeds = {};

  CoverSeeds._stored(
    AppDatabase this._db,
    this._seeds,
  );

  final AppDatabase? _db;
  final Map<ArtworkUrl, CoverSeed> _seeds;

  /// Every stored colour, in one query. Colours of covers not used any more go
  /// first, so the table does not grow for ever.
  static Future<CoverSeeds> load(AppDatabase db) async {
    await db.customStatement(
      'DELETE FROM cover_colors WHERE artwork_url NOT IN '
      '(SELECT artwork_url FROM podcasts WHERE artwork_url IS NOT NULL)',
    );
    final rows = await db.select(db.coverColors).get();
    return CoverSeeds._stored(
      db,
      {
        for (final row in rows) ?ArtworkUrl.tryParse(row.artworkUrl): CoverSeed(row.seed),
      },
    );
  }

  /// The cover at [artworkUrl] changed: its colour is read again. The old one
  /// stays in memory until then.
  Future<void> forget(ArtworkUrl artworkUrl) async {
    final db = _db;
    if (db == null) return;
    await (db.delete(db.coverColors)..where((c) => c.artworkUrl.equals('$artworkUrl'))).go();
  }

  /// Keeps the colour of the cover at [artworkUrl].
  Future<void> save(
    ArtworkUrl artworkUrl,
    CoverSeed seed,
  ) async {
    _seeds[artworkUrl] = seed;
    final db = _db;
    if (db == null) return;
    await db
        .into(db.coverColors)
        .insertOnConflictUpdate(
          CoverColorsCompanion.insert(
            artworkUrl: artworkUrl.toString(),
            seed: seed.value,
          ),
        );
  }

  /// The colour of the cover at [artworkUrl], when read before.
  CoverSeed? operator [](ArtworkUrl artworkUrl) {
    return _seeds[artworkUrl];
  }
}
