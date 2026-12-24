/// The shows of the podcasts folder, as database rows: see
/// [LocalShowStore].
library;

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../data/rss_feed.dart';
import '../db/database.dart';
import '../library/library_order.dart';
import '../library/stored_feeds.dart';
import '../models/podcast_episode.dart';
import 'local_scanner.dart';

/// Writes and reads the rows found by scans of the podcasts folder. The
/// callers group the writes in transactions.
class LocalShowStore {
  LocalShowStore(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      _stored = StoredFeeds(_db);

  final DateTime Function() _clock;
  final AppDatabase _db;
  final StoredFeeds _stored;

  /// Deletes the stored shows in [inFeed]. With [keepInUse], the episodes of
  /// the queue or the player stay, with their show.
  Future<void> delete(
    bool Function(String feedUrl) inFeed, {
    bool keepInUse = false,
  }) async {
    final urls = [
      for (final url in await _localFeedUrls())
        if (inFeed(url)) url,
    ];
    if (urls.isEmpty) return;
    await (_db.delete(_db.localFiles)..where((f) => f.feedUrl.isIn(urls))).go();
    final marks = List.filled(urls.length, '?').join(', ');
    final variables = [for (final url in urls) Variable<String>(url)];
    final unlessInUse = keepInUse
        ? ' AND episode_key NOT IN (${StoredFeeds.inUseKeysSql})'
        : '';
    await _db.customUpdate(
      'DELETE FROM episodes WHERE feed_url IN ($marks)$unlessInUse',
      updateKind: UpdateKind.delete,
      updates: {_db.episodes},
      variables: variables,
    );
    await _db.customUpdate(
      'DELETE FROM podcasts WHERE feed_url IN ($marks) '
      'AND feed_url NOT IN (SELECT feed_url FROM episodes)',
      updateKind: UpdateKind.delete,
      updates: {_db.podcasts},
      variables: variables,
    );
  }

  /// Forgets the links of the folders in [inFolder].
  Future<void> deleteLinks(bool Function(String folderUrl) inFolder) async {
    final urls = [
      for (final row in await _db.select(_db.folderLinks).get())
        if (inFolder(row.folderUrl)) row.folderUrl,
    ];
    await (_db.delete(
      _db.folderLinks,
    )..where((l) => l.folderUrl.isIn(urls))).go();
  }

  /// What the previous scans read, for the shows matching [inFeed].
  Future<KnownFiles> knownFiles(bool Function(String feedUrl) inFeed) async {
    final rows = await _db.select(_db.localFiles).join([
      innerJoin(
        _db.episodes,
        _db.episodes.episodeKey.equalsExp(_db.localFiles.episodeKey),
      ),
    ]).get();
    return {
      for (final row in rows)
        if (row.readTable(_db.localFiles) case final file
            when inFeed(file.feedUrl))
          row.readTable(_db.episodes).guid: ScannedFile(
            artist: file.artist,
            episode: StoredFeeds.episodeOf(row.readTable(_db.episodes)),
            modified: DateTime.fromMillisecondsSinceEpoch(file.modifiedMs),
            sizeInBytes: file.sizeInBytes,
          ),
    };
  }

  /// The feed that each folder of [folder] names, by folder URL.
  Future<Map<String, Uri>> links(String folder) async {
    final prefix = folderUrl(folder);
    return {
      for (final row in await _db.select(_db.folderLinks).get())
        if (row.folderUrl.startsWith(prefix))
          row.folderUrl: Uri.parse(row.feedUrl),
    };
  }

  /// Writes [show] when it changed; returns whether it did.
  Future<bool> store(ScannedShow show) async {
    final feedUrl = show.podcast.feedUrl;
    final url = feedUrl.toString();
    final before = {
      for (final row
          in await (_db.select(_db.episodes)
                ..where((e) => e.feedUrl.equals(url))
                ..orderBy([(e) => OrderingTerm(expression: e.feedOrder)]))
              .get())
        row.episodeKey: row,
    };
    final podcastRow = await (_db.select(
      _db.podcasts,
    )..where((p) => p.feedUrl.equals(url))).getSingleOrNull();
    final keys = [for (final f in show.files) EpisodeKey(feedUrl, f.path)];
    final podcast = show.podcast;
    final unchanged =
        show.filesRead == 0 &&
        listEquals(keys, before.keys.toList()) &&
        podcastRow != null &&
        podcastRow.title == podcast.title &&
        podcastRow.author == podcast.author &&
        podcastRow.artworkUrl == podcast.artworkUrl?.toString();
    if (unchanged) return false;

    final now = _clock();
    // A new show goes at the end of the library.
    await appendToLibrary(_db, feedUrl);
    await _db
        .into(_db.podcasts)
        .insertOnConflictUpdate(
          PodcastsCompanion.insert(
            artworkUrl: Value(podcast.artworkUrl?.toString()),
            author: Value(podcast.author),
            feedUrl: url,
            title: podcast.title,
          ),
        );
    for (final (order, file) in show.files.indexed) {
      final key = keys[order];
      await _db
          .into(_db.episodes)
          .insertOnConflictUpdate(
            StoredFeeds.rowOf(
              feedUrl,
              file.episode,
              order,
              firstSeenAt: before[key]?.firstSeenAt ?? now,
            ),
          );
      await _db
          .into(_db.localFiles)
          .insertOnConflictUpdate(
            LocalFilesCompanion.insert(
              artist: Value(file.artist),
              episodeKey: key,
              feedUrl: url,
              modifiedMs: file.modified.millisecondsSinceEpoch,
              sizeInBytes: file.sizeInBytes,
            ),
          );
    }
    final gone = before.keys.toSet().difference(keys.toSet());
    if (gone.isNotEmpty) {
      await (_db.delete(
        _db.episodes,
      )..where((e) => e.episodeKey.isIn(gone))).go();
      await (_db.delete(
        _db.localFiles,
      )..where((f) => f.episodeKey.isIn(gone))).go();
    }
    return true;
  }

  /// The stored shows of [folder], sorted by title.
  Future<List<PodcastFeed>> storedShows(String folder) async {
    final prefix = folderUrl(folder);
    final shows = [
      for (final url in await _localFeedUrls())
        if (url.startsWith(prefix)) ?await _stored.read(Uri.parse(url)),
    ].where((show) => show.episodes.isNotEmpty).toList();
    shows.sort(
      (a, b) => a.podcast.title.toLowerCase().compareTo(
        b.podcast.title.toLowerCase(),
      ),
    );
    return shows;
  }

  Future<void> storeLinks(Map<String, Uri> links) async {
    await _db.batch(
      (batch) => batch.insertAllOnConflictUpdate(_db.folderLinks, [
        for (final MapEntry(key: folder, value: feed) in links.entries)
          FolderLinksCompanion.insert(feedUrl: '$feed', folderUrl: folder),
      ]),
    );
  }

  Future<List<String>> _localFeedUrls() async => [
    for (final row
        in await (_db.selectOnly(_db.podcasts)
              ..addColumns([_db.podcasts.feedUrl])
              ..where(_db.podcasts.feedUrl.like('file:%')))
            .get())
      row.read(_db.podcasts.feedUrl)!,
  ];
}

/// The prefix shared by the feed URLs of every show under [folder].
String folderUrl(String folder) => Uri.directory(folder).toString();
