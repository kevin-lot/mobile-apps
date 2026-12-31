// Drift makes the schema from this file: no rule of Hardening changes it.
// ignore_for_file: hardening/declaration_order
// ignore_for_file: hardening/function_body
// ignore_for_file: hardening/no_else
// ignore_for_file: hardening/short_comments
// ignore_for_file: hardening/sorted_arguments
// ignore_for_file: hardening/sorted_functions
// ignore_for_file: hardening/sorted_parameters

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'database.steps.dart';
import 'imports/feed_cache_importer.dart';
import 'imports/json_copies_importer.dart';
import 'imports/library_order_importer.dart';
import 'imports/subscriptions_importer.dart';

part 'database.g.dart';

/// The dominant colour of each cover, the seed of its podcast's colours:
/// read from the image once, not at each start of the app.
@DataClassName('CoverColorRow')
class CoverColors extends Table {
  TextColumn get artworkUrl => text()();

  /// ARGB.
  IntColumn get seed => integer()();

  @override
  Set<Column> get primaryKey => {artworkUrl};
}

/// Podcasts the user follows ("On air").
@DataClassName('SubscriptionRow')
class Subscriptions extends Table {
  /// Its [Podcasts] row: title, artwork, ids.
  TextColumn get feedUrl => text()();
  DateTimeColumn get subscribedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {feedUrl};
}

/// Every podcast that was read: a feed, subscribed or not, or a folder. The
/// headers of the last answer make the next read cheap.
@DataClassName('PodcastRow')
class Podcasts extends Table {
  TextColumn get feedUrl => text()();
  TextColumn get title => text()();
  TextColumn get author => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get artworkUrl => text().nullable()();
  TextColumn get link => text().nullable()();

  /// Podcast Index and Apple Podcasts ids, when known.
  IntColumn get podcastIndexId => integer().nullable()();
  IntColumn get itunesId => integer().nullable()();

  /// HTTP validators of the last response: the next fetch asks "changed
  /// since?" and usually gets a body-less 304.
  TextColumn get etag => text().nullable()();
  TextColumn get lastModified => text().nullable()();

  /// [fetchedAt] also moves with a 304 or a scan of the folder. [changedAt]
  /// moves only with new content.
  DateTimeColumn get fetchedAt => dateTime().nullable()();
  DateTimeColumn get changedAt => dateTime().nullable()();

  /// When its page was last open: episodes first seen after are "new".
  /// Null: never stored as a feed of its own (nothing is new).
  DateTimeColumn get seenAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {feedUrl};
}

/// The episodes of the [Podcasts], merged from each read of their feed.
/// See design/podkast/architecture.md, "How data is kept".
@DataClassName('EpisodeRow')
@TableIndex(columns: {#feedUrl, #publishedAt}, name: 'episodes_by_feed')
class Episodes extends Table {
  /// `feedUrl#guid`: the key of [EpisodeProgressEntries] and [Downloads].
  TextColumn get episodeKey => text()();
  TextColumn get feedUrl => text()();

  /// Identifier within the feed: `<guid>`, or computed (`h1:`).
  TextColumn get guid => text()();
  TextColumn get title => text()();
  TextColumn get audioUrl => text()();
  TextColumn get mimeType => text().nullable()();
  IntColumn get sizeInBytes => integer().nullable()();

  /// In full (show notes, HTML).
  TextColumn get description => text().nullable()();
  DateTimeColumn get publishedAt => dateTime().nullable()();
  IntColumn get durationMs => integer().nullable()();
  TextColumn get imageUrl => text().nullable()();
  TextColumn get link => text().nullable()();

  /// Podlove chapters of the feed, as `encodeChapters` writes them.
  TextColumn get chapters => text().nullable()();

  /// The Podcasting 2.0 chapters file of the feed.
  TextColumn get chaptersUrl => text().nullable()();

  /// The chapters of [chaptersUrl], once read: `encodeChapters`. Cleared
  /// when the feed gives another URL.
  TextColumn get fetchedChapters => text().nullable()();

  /// Place in the last read of the feed (0 = first): orders undated
  /// episodes.
  IntColumn get feedOrder => integer()();

  /// When the episode first appeared: what makes it "new".
  DateTimeColumn get firstSeenAt => dateTime()();

  /// Gone from the feed, kept because it's in use (progress, download,
  /// queue). Null while in the feed.
  DateTimeColumn get removedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {episodeKey};
}

/// The last "Trending" list of Podcast Index, in order: Find podcasts shows
/// it at once, even offline, then refreshes it.
@DataClassName('TrendingRow')
class TrendingPodcasts extends Table {
  @override
  String get tableName => 'trending';

  /// 0 = first.
  IntColumn get position => integer()();

  /// `Podcast.toJson()`.
  TextColumn get podcastJson => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {position};
}

/// The categories of the podcasts in the library. The user makes them, and a
/// category with no podcast goes away.
@DataClassName('CategoryRow')
class Categories extends Table {
  IntColumn get id => integer()();

  TextColumn get name => text()();

  /// 0 = first.
  IntColumn get position => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The place of each podcast in the library, that the user sets:
/// subscriptions and folder shows. A new podcast goes at the end.
@DataClassName('LibraryOrderRow')
class LibraryOrder extends Table {
  /// The feed of the podcast, or the folder of a show.
  TextColumn get feedUrl => text()();

  /// 0 = first.
  IntColumn get position => integer()();

  /// The `id` of its category. Null: no category.
  IntColumn get categoryId => integer().nullable()();

  @override
  Set<Column> get primaryKey => {feedUrl};
}

/// What the last scan read from each audio file, so the next scan reads only
/// new or changed files.
@DataClassName('LocalFileRow')
class LocalFiles extends Table {
  /// The episode's `feedUrl#guid` (its guid is the file path).
  TextColumn get episodeKey => text()();
  TextColumn get feedUrl => text()();

  /// The file's identity: rescanned when either changes.
  IntColumn get sizeInBytes => integer()();
  IntColumn get modifiedMs => integer()();

  /// From the tags: the show's author is the most common one.
  TextColumn get artist => text().nullable()();

  @override
  Set<Column> get primaryKey => {episodeKey};
}

/// The folders of the podcasts folder that have a `.podkast.json`, with the
/// feed that it names: design/podkast/feature/downloads-in-folder.md.
@DataClassName('FolderLinkRow')
class FolderLinks extends Table {
  /// The folder, as the feed URL of its show (`file:///…/Title/`).
  TextColumn get folderUrl => text()();
  TextColumn get feedUrl => text()();

  @override
  Set<Column> get primaryKey => {folderUrl};
}

/// [done]: rows of the old private downloads only. A done file is in the
/// podcasts folder now, with no row.
enum DownloadStatus { downloading, done, failed }

/// The downloads that run or failed. The episode and its podcast are their
/// [Episodes] and [Podcasts] rows, kept while the row is there.
@DataClassName('DownloadRow')
class Downloads extends Table {
  /// `PodcastEpisode.key`: its [Episodes] row.
  TextColumn get episodeKey => text()();
  TextColumn get filePath => text()();
  IntColumn get status => intEnum<DownloadStatus>()();
  IntColumn get receivedBytes => integer().withDefault(const Constant(0))();
  IntColumn get totalBytes => integer().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {episodeKey};
}

/// The files that the app downloaded into the podcasts folder. The app can
/// delete them, also under a title that the feed changed after.
@DataClassName('DownloadedFileRow')
class DownloadedFiles extends Table {
  TextColumn get path => text()();

  @override
  Set<Column> get primaryKey => {path};
}

/// Episodes to play after the current one, in order: their [Episodes]
/// rows, kept while queued.
@DataClassName('QueueRow')
class QueueItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get position => integer()();
  TextColumn get episodeKey => text()();
}

/// The episode in the player when the app last ran, in one row. The mini
/// player offers to resume it.
@DataClassName('CurrentEpisodeRow')
class CurrentEpisode extends Table {
  IntColumn get id => integer().withDefault(const Constant(0))();

  /// Its [Episodes] row, kept while in the player.
  TextColumn get episodeKey => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// How far the user got in each episode (online or local).
@DataClassName('EpisodeProgressRow')
class EpisodeProgressEntries extends Table {
  @override
  String get tableName => 'episode_progress';

  /// `PodcastEpisode.key`.
  TextColumn get episodeKey => text()();
  IntColumn get positionMs => integer()();
  IntColumn get durationMs => integer().nullable()();

  /// Listened to the end ("Played"). Cleared when started again.
  BoolColumn get finished => boolean().withDefault(const Constant(false))();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column> get primaryKey => {episodeKey};
}

/// Apple Podcasts ratings (France), refreshed every few days. A row with no
/// rating means Apple has none (or doesn't know the podcast).
@DataClassName('AppleRatingRow')
class AppleRatingCache extends Table {
  @override
  String get tableName => 'apple_ratings';

  TextColumn get feedUrl => text()();
  IntColumn get itunesId => integer().nullable()();
  RealColumn get average => real().nullable()();
  IntColumn get count => integer().nullable()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {feedUrl};
}

@DriftDatabase(
  tables: [
    Subscriptions,
    Podcasts,
    Episodes,
    Downloads,
    QueueItems,
    CurrentEpisode,
    EpisodeProgressEntries,
    AppleRatingCache,
    CoverColors,
    TrendingPodcasts,
    LocalFiles,
    Categories,
    LibraryOrder,
    FolderLinks,
    DownloadedFiles,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// The app database, in the app's private data directory.
  factory AppDatabase.open() => AppDatabase(
    driftDatabase(
      name: 'podkast',
      native: const DriftNativeOptions(databaseDirectory: getApplicationSupportDirectory),
    ),
  );

  /// To change it: edit the tables, bump this, run `dart run drift_dev
  /// make-migrations`, then write the step. History: design/podkast/database-schema.md.
  @override
  int get schemaVersion => 15;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: stepByStep(
      from10To11: (m, schema) async {
        await m.addColumn(
          schema.episodes,
          schema.episodes.chapters,
        );
        await m.addColumn(
          schema.episodes,
          schema.episodes.chaptersUrl,
        );
        await m.addColumn(
          schema.episodes,
          schema.episodes.fetchedChapters,
        );
        // Read each feed again: a 304 would keep the rows without chapters.
        await m.database.customStatement('UPDATE podcasts SET etag = NULL, last_modified = NULL');
      },
      from11To12: (m, schema) async {
        await m.createTable(schema.libraryOrder);
        await LibraryOrderImporter(db: m.database, schema: schema).run();
      },
      from12To13: (m, schema) async {
        // The next scan of the folder reads the links.
        await m.createTable(schema.folderLinks);
      },
      from13To14: (m, schema) async {
        // No category yet: each podcast keeps its place.
        await m.createTable(schema.categories);
        await m.addColumn(
          schema.libraryOrder,
          schema.libraryOrder.categoryId,
        );
      },
      from14To15: (m, schema) async {
        // Empty: the names in the feeds tell the downloads of before.
        await m.createTable(schema.downloadedFiles);
      },
      from3To4: (m, schema) async {
        await m.createTable(schema.appleRatings);
      },
      from4To5: (m, schema) async {
        await m.createTable(schema.podcasts);
        await m.createTable(schema.episodes);
        await m.create(schema.episodesByFeed);
        await m.createTable(schema.trending);
        await FeedCacheImporter(db: m.database, schema: schema).run();
        await m.deleteTable('feed_cache');
      },
      from5To6: (m, schema) async {
        await m.createTable(schema.localFiles);
      },
      from6To7: (m, schema) async {
        final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        await JsonCopiesImporter(db: m.database, now: now, schema: schema).run();
        // `feed_url#guid`, as `episodeKey` builds it.
        const key = CustomExpression<String>(
          "json_extract(podcast_json, '\$.feedUrl') || '#' || "
          "json_extract(episode_json, '\$.guid')",
        );
        await m.alterTable(
          TableMigration(
            schema.queueItems,
            columnTransformer: {schema.queueItems.episodeKey: key},
            newColumns: [schema.queueItems.episodeKey],
          ),
        );
        await m.alterTable(
          TableMigration(
            schema.currentEpisode,
            columnTransformer: {schema.currentEpisode.episodeKey: key},
            newColumns: [schema.currentEpisode.episodeKey],
          ),
        );
        // Its key was there already: the JSON columns just go.
        await m.alterTable(TableMigration(schema.downloads));
      },
      from7To8: (m, schema) async {
        await m.addColumn(schema.podcasts, schema.podcasts.seenAt);
        // Nothing is new yet: from now on.
        await m.database.customStatement(
          "UPDATE podcasts SET seen_at = CAST(strftime('%s', 'now') AS INTEGER) "
          "WHERE feed_url NOT LIKE 'file:%'",
        );
      },
      from8To9: (m, schema) async {
        await SubscriptionsImporter(db: m.database, schema: schema).run();
        await m.alterTable(TableMigration(schema.subscriptions));
      },
      from9To10: (m, schema) async {
        await m.createTable(schema.coverColors);
      },
    ),
  );
}
