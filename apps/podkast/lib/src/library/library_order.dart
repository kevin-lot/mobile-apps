/// The order of the podcasts in the library, and their categories: see
/// [LibraryOrderStore].
library;

import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../db/database.dart';
import '../models/addresses.dart';
import '../models/category.dart';
import '../models/podcast.dart';

/// The categories and the place of each podcast, in memory and in the database.
/// The user moves them; a new podcast goes at the end, with no category.
class LibraryOrderStore extends ChangeNotifier {
  LibraryOrderStore(this._db);

  List<LibrarySection> _sections = const [];

  /// The changes not yet in the database: until then, its rows are old.
  int _writing = 0;

  final AppDatabase _db;
  StreamSubscription<List<TypedResult>>? _rows;

  /// The place of each podcast, 0 first, from the first category to the
  /// podcasts with no category.
  Map<FeedUrl, int> get positions {
    return {
      for (final (i, url) in _sections.expand((section) => section.podcasts).indexed) url: i,
    };
  }

  /// The categories in their order, then the podcasts with no category. A new
  /// list after each change.
  List<LibrarySection> get sections {
    return _sections;
  }

  /// Makes a category with [podcast] in it, after the others.
  Future<CategoryId> addCategory(
    CategoryName name,
    FeedUrl podcast,
  ) async {
    final id = CategoryId(
      1 +
          _sections.fold(
            0,
            (last, section) => max(last, section.category?.id.value ?? 0),
          ),
    );
    await _change(
      (sections) => [
        ..._without(sections, podcast),
        LibrarySection(
          category: PodcastCategory(id: id, name: name),
          podcasts: [podcast],
        ),
      ],
    );
    return id;
  }

  /// Its podcasts stay in the library, with no category.
  Future<void> deleteCategory(CategoryId id) {
    return _change(
      (sections) => [
        for (final section in sections)
          section.category?.id == id
              ? LibrarySection(
                  category: null,
                  podcasts: section.podcasts,
                )
              : section,
      ],
    );
  }

  @override
  void dispose() {
    unawaited(_rows?.cancel());
    _rows = null;
    super.dispose();
  }

  /// Reads the places, then follows them: a new subscription or folder show
  /// gets its place from the database.
  Future<void> load() async {
    _take(await _ordered().get());
    await _rows?.cancel();
    _rows = _ordered().watch().listen(_take);
  }

  /// Puts the category [id] before the category [before], or after all the
  /// others.
  Future<void> moveCategory(
    CategoryId id, {
    required CategoryId? before,
  }) {
    return _change((sections) {
      final moved = sections.where((s) => s.category?.id == id);
      final others = [
        for (final section in sections)
          if (section.category?.id != id) section,
      ];
      final at = others.indexWhere((s) => s.category?.id == before);
      return [
        ...others.take(at < 0 ? others.length : at),
        ...moved,
        if (at >= 0) ...others.skip(at),
      ];
    });
  }

  /// Puts [podcast] in [category] (null: none), before the podcast [before],
  /// or after the others.
  Future<void> movePodcast(
    FeedUrl podcast, {
    required FeedUrl? before,
    required CategoryId? category,
  }) {
    return _change((sections) {
      final others = _without(sections, podcast);
      // The category can be gone: then the podcast has none.
      final target = others.where((s) => s.category?.id == category).firstOrNull;
      if (target == null) {
        return [
          ...others,
          LibrarySection(category: null, podcasts: [podcast]),
        ];
      }
      final at = before == null ? -1 : target.podcasts.indexOf(before);
      return [
        for (final section in others)
          section == target
              ? LibrarySection(
                  category: target.category,
                  podcasts: [...target.podcasts]
                    ..insert(
                      at < 0 ? target.podcasts.length : at,
                      podcast,
                    ),
                )
              : section,
      ];
    });
  }

  Future<void> renameCategory(
    CategoryId id,
    CategoryName name,
  ) {
    return _change(
      (sections) => [
        for (final section in sections)
          section.category?.id == id
              ? LibrarySection(
                  category: PodcastCategory(id: id, name: name),
                  podcasts: section.podcasts,
                )
              : section,
      ],
    );
  }

  /// Does [change] in memory at once, then on the rows of the database: a place
  /// written since the last read (a subscribe) stays.
  Future<void> _change(List<LibrarySection> Function(List<LibrarySection> sections) change) async {
    _show(_tidy(change(_sections)));
    _writing++;
    try {
      await _db.transaction(() async {
        final stored = _sectionsOf(await _ordered().get());
        await _write(_tidy(change(stored)));
      });
    } finally {
      _writing--;
    }
    if (_writing == 0 && _rows != null) _take(await _ordered().get());
  }

  /// The places with their category, in the order of the screen.
  Selectable<TypedResult> _ordered() {
    final categories = _db.categories;
    final order = _db.libraryOrder;
    return _db.select(order).join([
      leftOuterJoin(
        categories,
        categories.id.equalsExp(order.categoryId),
      ),
    ])..orderBy([
      OrderingTerm(
        expression: categories.position,
        nulls: NullsOrder.last,
      ),
      OrderingTerm(expression: order.position),
    ]);
  }

  List<LibrarySection> _sectionsOf(List<TypedResult> rows) {
    final podcasts = <PodcastCategory?, List<FeedUrl>>{};
    for (final row in rows) {
      final url = FeedUrl.tryParse(row.readTable(_db.libraryOrder).feedUrl);
      if (url == null) continue;
      final stored = row.readTableOrNull(_db.categories);
      final name = CategoryName.tryParse(stored?.name ?? '');
      final category = stored == null || name == null ? null : PodcastCategory(id: CategoryId(stored.id), name: name);
      podcasts.putIfAbsent(category, () => []).add(url);
    }
    return _tidy([
      for (final MapEntry(:key, :value) in podcasts.entries) LibrarySection(category: key, podcasts: value),
    ]);
  }

  void _show(List<LibrarySection> sections) {
    if (listEquals(sections, _sections)) return;
    _sections = List.unmodifiable(sections);
    notifyListeners();
  }

  void _take(List<TypedResult> rows) {
    if (_writing == 0) _show(_sectionsOf(rows));
  }

  Future<void> _write(List<LibrarySection> sections) async {
    await _db.delete(_db.libraryOrder).go();
    await _db.delete(_db.categories).go();
    var place = 0;
    await _db.batch((batch) {
      for (final (i, LibrarySection(:category, :podcasts)) in sections.indexed) {
        if (category != null) {
          batch.insert(
            _db.categories,
            CategoriesCompanion.insert(
              id: Value(category.id.value),
              name: category.name.value,
              position: i,
            ),
          );
        }
        batch.insertAll(
          _db.libraryOrder,
          [
            for (final (i, url) in podcasts.indexed)
              LibraryOrderCompanion.insert(
                categoryId: Value(category?.id.value),
                feedUrl: '$url',
                position: place + i,
              ),
          ],
        );
        place += podcasts.length;
      }
    });
  }
}

/// A category with its podcasts, in the order of the user.
@immutable
class LibrarySection {
  const LibrarySection({
    required this.category,
    required this.podcasts,
  });

  /// Null: the podcasts with no category, always the last section.
  final PodcastCategory? category;

  final List<FeedUrl> podcasts;

  @override
  int get hashCode {
    return Object.hash(category, Object.hashAll(podcasts));
  }

  @override
  bool operator ==(Object other) {
    return other is LibrarySection && other.category == category && listEquals(other.podcasts, podcasts);
  }
}

/// Puts [feedUrl] at the end of the library, unless it has a place.
Future<void> appendToLibrary(
  AppDatabase db,
  FeedUrl feedUrl,
) {
  return db.customInsert(
    'INSERT OR IGNORE INTO library_order (feed_url, position) '
    'SELECT ?, COALESCE(MAX(position) + 1, 0) FROM library_order',
    updates: {db.libraryOrder},
    variables: [Variable(feedUrl.toString())],
  );
}

/// [podcasts] in the order of [positions]. A podcast without a place comes
/// after the others, by title.
List<Podcast> inLibraryOrder(
  Iterable<Podcast> podcasts,
  Map<FeedUrl, int> positions,
) {
  int compare(
    Podcast a,
    Podcast b,
  ) {
    return switch ((positions[a.feedUrl], positions[b.feedUrl])) {
      (final int x, final int y) => x.compareTo(y),
      (int(), null) => -1,
      (null, int()) => 1,
      _ => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    };
  }

  return podcasts.toList()..sort(compare);
}

/// Takes [feedUrl] out of the library: when it comes back, it goes at the end.
/// Its category goes too when it was the last one in it.
Future<void> removeFromLibrary(
  AppDatabase db,
  FeedUrl feedUrl,
) async {
  final url = feedUrl.toString();
  await (db.delete(db.libraryOrder)..where((o) => o.feedUrl.equals(url))).go();
  await db.customUpdate(
    'DELETE FROM categories WHERE id NOT IN '
    '(SELECT category_id FROM library_order WHERE category_id IS NOT NULL)',
    updateKind: UpdateKind.delete,
    updates: {db.categories},
  );
}

/// [sections] with no empty one, and one section at the end for the podcasts
/// with no category.
List<LibrarySection> _tidy(List<LibrarySection> sections) {
  final others = [
    for (final LibrarySection(:category, :podcasts) in sections)
      if (category == null) ...podcasts,
  ];
  return [
    for (final section in sections)
      if (section.category != null && section.podcasts.isNotEmpty) section,
    if (others.isNotEmpty) LibrarySection(category: null, podcasts: others),
  ];
}

List<LibrarySection> _without(
  List<LibrarySection> sections,
  FeedUrl podcast,
) {
  return [
    for (final LibrarySection(:category, :podcasts) in sections)
      LibrarySection(
        category: category,
        podcasts: [
          for (final url in podcasts)
            if (url != podcast) url,
        ],
      ),
  ];
}
