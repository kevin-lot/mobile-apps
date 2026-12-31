/// The files of the podcasts folder that the app can delete: see [FeedFiles].
library;

import 'dart:async';

import 'package:drift/drift.dart' show InsertMode;
import 'package:flutter/foundation.dart';

import '../db/database.dart';
import '../local/folder_names.dart';
import '../local/local_library.dart';
import '../models/addresses.dart';
import '../models/paths.dart';
import 'stored_feeds.dart';

/// Knows the downloads of the subscribed feeds. Every other file can be the
/// user's own: design/podkast/feature/downloads-in-folder.md.
class FeedFiles {
  FeedFiles({
    required this._db,
    required this._library,
  }) : _stored = StoredFeeds(_db);

  /// The files that the app downloaded: [DownloadedFiles].
  Set<FilePath> _downloaded = const {};

  /// The names that the app gives to the episodes of each feed.
  Map<FeedUrl, Set<FileKey>> _names = const {};

  /// Empty before the first read: then no file can go.
  Set<FeedUrl> _subscribed = const {};

  final AppDatabase _db;
  StreamSubscription<void>? _following;
  final LocalLibrary _library;
  final StoredFeeds _stored;

  /// Keeps that the app downloaded the file at [path].
  Future<void> addDownloaded(FilePath path) async {
    _downloaded = {..._downloaded, path};
    await _db
        .into(_db.downloadedFiles)
        .insert(
          DownloadedFilesCompanion.insert(path: path.value),
          mode: InsertMode.insertOrIgnore,
        );
  }

  Future<void> dispose() async {
    await _following?.cancel();
  }

  /// Reads again at each change, and tells [onChange].
  Future<void> follow(VoidCallback onChange) async {
    await _following?.cancel();
    _following = _db
        .customSelect(
          'SELECT 1',
          readsFrom: {
            _db.downloadedFiles,
            _db.episodes,
            _db.folderLinks,
            _db.subscriptions,
          },
        )
        .watch()
        .asyncMap((_) => read())
        .listen((_) => onChange());
  }

  /// Whether the app can delete the file at [path]: directly in the folder of
  /// a subscribed feed, downloaded by the app or named as an episode.
  bool holds(FilePath path) {
    final show = _library.folder?.showOf(path);
    if (show == null || show.file(path.name) != path) return false;
    final feed = _library.feedOf(FolderUrl.ofShow(show));
    if (feed == null || !_subscribed.contains(feed)) return false;
    return _downloaded.contains(path) || (_names[feed]?.contains(path.name.key) ?? false);
  }

  /// Reads the database now: a change can be on its way to [follow].
  Future<void> read() async {
    final episodes = await _stored.linkedEpisodes();
    final subscriptions = await _db.select(_db.subscriptions).get();
    final downloaded = await _db.select(_db.downloadedFiles).get();
    _names = {
      for (final MapEntry(key: feed, :value) in episodes.entries)
        feed: {for (final episode in value) episodeFileName(episode).key},
    };
    _subscribed = {
      for (final row in subscriptions) ?FeedUrl.tryParse(row.feedUrl),
    };
    _downloaded = {for (final row in downloaded) ?FilePath.tryParse(row.path)};
  }
}
