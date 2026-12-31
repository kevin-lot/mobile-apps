/// One-shot data step of the 11 → 12 migration: the grid of the library keeps
/// its order, by title, in the new [Schema12] `library_order` table.
library;

import 'package:drift/drift.dart';

import '../database.steps.dart';

extension type const _Show._(({String title, String url}) _value) {
  const _Show({
    required String title,
    required String url,
  }) : this._((title: title, url: url));

  String get title {
    return _value.title;
  }

  String get url {
    return _value.url;
  }
}

/// Gives each podcast of the library its place by title: the subscriptions and
/// the shows of the folder. Uses version 12 shapes, so later versions work.
class LibraryOrderImporter {
  LibraryOrderImporter({
    required this._db,
    required this._schema,
  });

  final GeneratedDatabase _db;
  final Schema12 _schema;

  Future<void> run() async {
    final rows = await _db
        .customSelect(
          'SELECT feed_url, title FROM podcasts '
          'WHERE feed_url IN (SELECT feed_url FROM subscriptions) '
          "OR (feed_url LIKE 'file:%' "
          'AND feed_url IN (SELECT feed_url FROM episodes))',
        )
        .get();
    final byTitle = [
      for (final row in rows)
        _Show(
          title: row.read<String>('title').toLowerCase(),
          url: row.read<String>('feed_url'),
        ),
    ]..sort((a, b) => a.title.compareTo(b.title));
    for (final (position, _Show(:url)) in byTitle.indexed) {
      await _db
          .into(_schema.libraryOrder)
          .insert(
            RawValuesInsertable(
              {
                'feed_url': Variable(url),
                'position': Variable(position),
              },
            ),
          );
    }
  }
}
