/// Podcasts and episodes as the database stores them, online or local: see
/// [StoredFeeds].
library;

import 'dart:async';

import 'package:drift/drift.dart';

import '../data/rss_feed.dart';
import '../db/database.dart';
import '../models/addresses.dart';
import '../models/byte_size.dart';
import '../models/chapter.dart';
import '../models/episode.dart';
import '../models/ids.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import '../playback/listening_history.dart' show minResumePosition;
import 'podcast_stats.dart';

/// Reads the rows of a feed and its listening summary. Online feeds and the
/// device folder write rows in different ways, but read them the same way.
class StoredFeeds {
  const StoredFeeds(this._db);

  /// The episode keys that the queue, the player and downloads point at. Their
  /// rows stay, even when gone from the feed.
  static const inUseKeysSql =
      'SELECT episode_key FROM downloads '
      'UNION SELECT episode_key FROM queue_items '
      'UNION SELECT episode_key FROM current_episode';

  final AppDatabase _db;

  /// Null when the row has no correct identifier or address of the audio.
  static Episode? episodeOf(EpisodeRow row) {
    final audioUrl = AudioUrl.tryParse(row.audioUrl);
    final guid = EpisodeId.tryParse(row.guid);
    if (audioUrl == null || guid == null) return null;
    return Episode(
      audioUrl: audioUrl,
      chapters: decodeChapters(row.chapters),
      chaptersUrl: ChaptersUrl.tryParse(row.chaptersUrl),
      description: row.description,
      duration: switch (row.durationMs) {
        final ms? => Duration(milliseconds: ms),
        null => null,
      },
      guid: guid,
      imageUrl: ArtworkUrl.tryParse(row.imageUrl),
      link: _uri(row.link),
      mimeType: row.mimeType,
      publishedAt: row.publishedAt?.toUtc(),
      sizeInBytes: ByteSize.tryParse(row.sizeInBytes),
      title: row.title,
    );
  }

  /// Null when the row has no correct address of the feed.
  static Podcast? podcastOf(PodcastRow row) {
    final feedUrl = FeedUrl.tryParse(row.feedUrl);
    if (feedUrl == null) return null;
    return Podcast(
      artworkUrl: ArtworkUrl.tryParse(row.artworkUrl),
      author: row.author,
      description: row.description,
      feedUrl: feedUrl,
      id: PodcastIndexId.tryParse(row.podcastIndexId),
      itunesId: ItunesId.tryParse(row.itunesId),
      link: _uri(row.link),
      title: row.title,
    );
  }

  /// The row of [episode], [order]th in its feed.
  static EpisodesCompanion rowOf(
    FeedUrl feedUrl,
    Episode episode,
    int order, {
    required DateTime firstSeenAt,
  }) => EpisodesCompanion.insert(
    audioUrl: episode.audioUrl.toString(),
    chapters: Value(
      episode.chapters.isEmpty ? null : encodeChapters(episode.chapters),
    ),
    chaptersUrl: Value(episode.chaptersUrl?.toString()),
    description: Value(episode.description),
    durationMs: Value(episode.duration?.inMilliseconds),
    episodeKey: EpisodeKey(feedUrl, episode.guid).value,
    feedOrder: order,
    feedUrl: feedUrl.toString(),
    firstSeenAt: firstSeenAt,
    guid: episode.guid.value,
    imageUrl: Value(episode.imageUrl?.toString()),
    link: Value(episode.link?.toString()),
    mimeType: Value(episode.mimeType),
    publishedAt: Value(episode.publishedAt),
    // Back in the feed (or still there): not removed.
    removedAt: const Value(null),
    sizeInBytes: Value(episode.sizeInBytes?.value),
    title: episode.title,
  );

  /// One `?` for each value of [variables].
  static String _marks(List<Variable<String>> variables) =>
      List.filled(variables.length, '?').join(', ');

  static Uri? _uri(String? value) => value == null ? null : Uri.tryParse(value);

  static List<Variable<String>> _variables(Iterable<FeedUrl> urls) => [
    for (final url in urls) Variable<String>(url.toString()),
  ];

  /// The artworks of the stored podcasts among [feedUrls].
  Future<Set<ArtworkUrl>> artworksOf(Iterable<FeedUrl> feedUrls) async {
    final rows = await (_db.select(
      _db.podcasts,
    )..where((p) => p.feedUrl.isIn([for (final u in feedUrls) '$u']))).get();
    return {for (final row in rows) ?ArtworkUrl.tryParse(row.artworkUrl)};
  }

  /// When the podcast was last read from its source; null: never.
  Future<DateTime?> fetchedAt(FeedUrl feedUrl) async =>
      (await _row(feedUrl.toString()))?.fetchedAt;

  /// Deletes the feeds of [feedUrls] and their episodes. What the queue, the
  /// player or a download points at stays.
  Future<void> forgetFeeds(Iterable<FeedUrl> feedUrls) async {
    final urls = _variables(feedUrls);
    if (urls.isEmpty) return;
    await _forget('feed_url IN (${_marks(urls)})', urls);
  }

  /// Deletes the online feeds that nobody follows, and their episodes. The
  /// `file:` shows belong to the local library. What is in use stays.
  Future<void> forgetUnsubscribedFeeds() => _forget(
    "feed_url NOT LIKE 'file:%' "
    'AND feed_url NOT IN (SELECT feed_url FROM subscriptions)',
    const [],
  );

  /// The stored episodes of [keys], with their podcasts, by key; keys
  /// without a row are left out.
  Future<Map<EpisodeKey, PodcastEpisode>> itemsOf(
    Iterable<EpisodeKey> keys,
  ) async {
    final wanted = {for (final key in keys) key.value};
    if (wanted.isEmpty) return {};
    final rows =
        await (_joinPodcasts()..where(_db.episodes.episodeKey.isIn(wanted)))
            .get();
    return {
      for (final row in rows)
        EpisodeKey.stored(row.readTable(_db.episodes).episodeKey): ?_itemOf(
          row,
        ),
    };
  }

  /// Stores the episode of [item] unless it's stored already, before the
  /// queue, the player or a download points at it.
  Future<void> keep(PodcastEpisode item) async {
    await keepPodcast(item.podcast);
    await _db
        .into(_db.episodes)
        .insert(
          rowOf(
            item.podcast.feedUrl,
            item.episode,
            0,
            firstSeenAt: DateTime.now(),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  /// Stores [podcast] unless it's stored already; a stored one gets what
  /// it lacks (ids from a directory, artwork), the feed's details win.
  Future<void> keepPodcast(Podcast podcast) async {
    final url = podcast.feedUrl.toString();
    await _db
        .into(_db.podcasts)
        .insert(
          PodcastsCompanion.insert(
            artworkUrl: Value(podcast.artworkUrl?.toString()),
            author: Value(podcast.author),
            description: Value(podcast.description),
            feedUrl: url,
            itunesId: Value(podcast.itunesId?.value),
            link: Value(podcast.link?.toString()),
            podcastIndexId: Value(podcast.id?.value),
            title: podcast.title,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await _db.customUpdate(
      'UPDATE podcasts SET '
      'artwork_url = COALESCE(artwork_url, ?2), '
      'link = COALESCE(link, ?3), '
      'podcast_index_id = COALESCE(podcast_index_id, ?4), '
      'itunes_id = COALESCE(itunes_id, ?5) '
      'WHERE feed_url = ?1',
      updates: {_db.podcasts},
      variables: [
        Variable<String>(url),
        Variable<String>(podcast.artworkUrl?.toString()),
        Variable<String>(podcast.link?.toString()),
        Variable<int>(podcast.id?.value),
        Variable<int>(podcast.itunesId?.value),
      ],
    );
  }

  /// The episodes of the subscribed feeds that a folder names, with what their
  /// file name needs. Those gone from their feed are left out.
  Future<Map<FeedUrl, List<Episode>>> linkedEpisodes() async =>
      _byFeed(await _linkedEpisodes().get());

  /// Notes that shows of the device were read at [date]. No page shows this
  /// date, so nothing is told to the pages: an unchanged scan redraws nothing.
  Future<void> markScanned(Iterable<FeedUrl> feedUrls, DateTime date) async {
    final urls = _variables(feedUrls);
    if (urls.isEmpty) return;
    await _db.customUpdate(
      'UPDATE podcasts SET fetched_at = ? WHERE feed_url IN (${_marks(urls)})',
      updateKind: UpdateKind.update,
      updates: const {},
      variables: [Variable<DateTime>(date), ...urls],
    );
  }

  /// The stored feed, or null when never stored.
  Future<PodcastFeed?> read(FeedUrl feedUrl) async {
    final row = await _row(feedUrl.toString());
    return row == null ? null : _feedOf(row);
  }

  /// The stored feed, on every change; null while never stored. The tables are
  /// watched whole: an online feed reads again only when its row changed.
  Stream<PodcastFeed?> watch(FeedUrl feedUrl) {
    final url = feedUrl.toString();
    final marked = !feedUrl.isFolder;
    PodcastRow? last;
    var first = true;
    Future<_Read> read(_) async {
      final row = await _row(url);
      if (!first && marked && row == last) return const _Read.same();
      first = false;
      last = row;
      return _Read(row == null ? null : await _feedOf(row));
    }

    return _db
        .customSelect('SELECT 1', readsFrom: {_db.podcasts, _db.episodes})
        .watch()
        .asyncMap(read)
        .where((read) => !read.same)
        .map((read) => read.feed);
  }

  /// For each stored podcast, live: episodes started, not finished, and new
  /// (first seen after [Podcasts.seenAt], not started).
  Stream<Map<FeedUrl, ListeningCounts>> watchCounts() => _db
      .customSelect(
        'SELECT e.feed_url AS feed, '
        'COALESCE(SUM(p.finished = 0 AND p.position_ms >= ?1), 0) '
        '  AS started, '
        'SUM(COALESCE(p.finished, 0) = 0) AS unplayed, '
        'COALESCE(SUM(s.seen_at IS NOT NULL AND e.first_seen_at > s.seen_at '
        '  AND e.removed_at IS NULL AND COALESCE(p.finished, 0) = 0 '
        '  AND COALESCE(p.position_ms, 0) < ?1), 0) AS fresh '
        'FROM episodes e '
        'JOIN podcasts s ON s.feed_url = e.feed_url '
        'LEFT JOIN episode_progress p ON p.episode_key = e.episode_key '
        'GROUP BY e.feed_url',
        readsFrom: {_db.episodes, _db.episodeProgressEntries, _db.podcasts},
        variables: [Variable<int>(minResumePosition.inMilliseconds)],
      )
      .watch()
      .map(
        (rows) => {
          for (final row in rows)
            ?FeedUrl.tryParse(row.read<String>('feed')): ListeningCounts(
              started: row.read<int>('started'),
              unplayed: row.read<int>('unplayed'),
              fresh: row.read<int>('fresh'),
            ),
        },
      );

  /// The latest episodes of the subscriptions, newest first, live: the
  /// "Latest episodes" list. Episodes gone from their feed are left out.
  Stream<List<PodcastEpisode>> watchLatest({int limit = 100}) {
    final subscribed = _db.selectOnly(_db.subscriptions)
      ..addColumns([_db.subscriptions.feedUrl]);
    final query = _joinPodcasts()
      ..where(
        _db.episodes.feedUrl.isInQuery(subscribed) &
            _db.episodes.removedAt.isNull() &
            _db.episodes.publishedAt.isNotNull(),
      )
      ..orderBy([
        OrderingTerm(
          expression: _db.episodes.publishedAt,
          mode: OrderingMode.desc,
        ),
      ])
      ..limit(limit);
    return query.watch().map((rows) => [for (final row in rows) ?_itemOf(row)]);
  }

  /// [linkedEpisodes], live.
  Stream<Map<FeedUrl, List<Episode>>> watchLinkedEpisodes() =>
      _linkedEpisodes().watch().map(_byFeed);

  /// The listening summary, computed by the database, with the rhythm of
  /// publication.
  Stream<PodcastStats> watchStats(FeedUrl feedUrl) {
    final url = Variable<String>(feedUrl.toString());
    final resumeMs = Variable<int>(minResumePosition.inMilliseconds);
    // Unfinished: what's left, from the resume point (none below 5 s).
    const leftMs =
        'MAX(COALESCE(p.duration_ms, e.duration_ms) - '
        'CASE WHEN p.position_ms >= ?2 THEN p.position_ms ELSE 0 END, 0)';
    final counts = _db.customSelect(
      'SELECT COUNT(*) AS total, '
      'COALESCE(SUM(p.finished = 1), 0) AS played, '
      'COALESCE(SUM(p.finished = 0 AND p.position_ms >= ?2), 0) AS started, '
      'COALESCE(SUM(CASE WHEN p.finished = 1 THEN 0 ELSE $leftMs END), 0) '
      '  AS left_ms, '
      'COALESCE(SUM(COALESCE(p.finished, 0) = 0 AND '
      '  COALESCE(p.duration_ms, e.duration_ms) IS NULL), 0) AS unknown, '
      'MIN(e.published_at) AS first_published '
      'FROM episodes e '
      'LEFT JOIN episode_progress p ON p.episode_key = e.episode_key '
      'WHERE e.feed_url = ?1',
      readsFrom: {_db.episodes, _db.episodeProgressEntries},
      variables: [url, resumeMs],
    );
    return counts.watchSingle().asyncMap((row) async {
      final firstPublished = row.read<int?>('first_published');
      return PodcastStats(
        cadence: await _cadence(url),
        firstPublished: firstPublished == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                firstPublished * 1000,
                isUtc: true,
              ),
        left: Duration(milliseconds: row.read<int>('left_ms')),
        leftIsPartial: row.read<int>('unknown') > 0,
        played: row.read<int>('played'),
        started: row.read<int>('started'),
        total: row.read<int>('total'),
      );
    });
  }

  Map<FeedUrl, List<Episode>> _byFeed(List<TypedResult> rows) {
    final byFeed = <FeedUrl, List<Episode>>{};
    for (final row in rows) {
      final feed = FeedUrl.tryParse(row.read(_db.episodes.feedUrl));
      final audioUrl = AudioUrl.tryParse(row.read(_db.episodes.audioUrl));
      final guid = EpisodeId.tryParse(row.read(_db.episodes.guid) ?? '');
      final title = row.read(_db.episodes.title);
      if (feed == null || audioUrl == null || guid == null || title == null) {
        continue;
      }
      final episode = Episode(
        audioUrl: audioUrl,
        guid: guid,
        mimeType: row.read(_db.episodes.mimeType),
        publishedAt: row.read(_db.episodes.publishedAt)?.toUtc(),
        title: title,
      );
      byFeed.putIfAbsent(feed, () => []).add(episode);
    }
    return byFeed;
  }

  /// The median gap between the latest 12 dated episodes, so a hiatus or a
  /// burst does not skew it. Null with fewer than 4.
  Future<Duration?> _cadence(Variable<String> url) async {
    final row = await _db
        .customSelect(
          'WITH recent AS ('
          '  SELECT published_at AS at FROM episodes '
          '  WHERE feed_url = ?1 AND published_at IS NOT NULL '
          '  ORDER BY published_at DESC LIMIT 12), '
          'gaps AS ('
          '  SELECT at - LAG(at) OVER (ORDER BY at) AS gap FROM recent), '
          'valid AS (SELECT gap FROM gaps WHERE gap IS NOT NULL) '
          'SELECT gap FROM valid '
          'WHERE (SELECT COUNT(*) FROM valid) >= 3 '
          'ORDER BY gap LIMIT 1 OFFSET (SELECT COUNT(*) FROM valid) / 2',
          readsFrom: {_db.episodes},
          variables: [url],
        )
        .getSingleOrNull();
    final seconds = row?.read<int>('gap');
    // Files with the same year only: no rhythm.
    return seconds == null || seconds == 0 ? null : Duration(seconds: seconds);
  }

  Future<PodcastFeed?> _feedOf(PodcastRow row) async {
    final podcast = podcastOf(row);
    if (podcast == null) return null;
    final episodes =
        await (_db.select(_db.episodes)
              ..where((e) => e.feedUrl.equals(row.feedUrl))
              ..orderBy([
                // Newest first, undated ones last, in feed order.
                (e) => OrderingTerm(
                  expression: e.publishedAt,
                  mode: OrderingMode.desc,
                  nulls: NullsOrder.last,
                ),
                (e) => OrderingTerm(expression: e.feedOrder),
              ]))
            .get();
    return PodcastFeed(
      cachedAt: row.fetchedAt,
      episodes: [for (final e in episodes) ?episodeOf(e)],
      podcast: podcast,
    );
  }

  /// [where] is built here from fixed text and `?` marks only.
  Future<void> _forget(String where, List<Variable<String>> variables) =>
      _db.transaction(() async {
        await _db.customUpdate(
          'DELETE FROM episodes WHERE $where '
          'AND episode_key NOT IN ($inUseKeysSql)',
          updateKind: UpdateKind.delete,
          updates: {_db.episodes},
          variables: variables,
        );
        await _db.customUpdate(
          'DELETE FROM podcasts WHERE $where '
          'AND feed_url NOT IN (SELECT feed_url FROM episodes)',
          updateKind: UpdateKind.delete,
          updates: {_db.podcasts},
          variables: variables,
        );
        // A row that stays has lost episodes: the next read must be a full one,
        // not a 304, and what it brings back is not new.
        await _db.customUpdate(
          'UPDATE podcasts SET etag = NULL, fetched_at = NULL, '
          'last_modified = NULL, seen_at = NULL WHERE $where',
          updateKind: UpdateKind.update,
          updates: {_db.podcasts},
          variables: variables,
        );
      });

  PodcastEpisode? _itemOf(TypedResult row) => switch ((
    podcastOf(row.readTable(_db.podcasts)),
    episodeOf(row.readTable(_db.episodes)),
  )) {
    (final podcast?, final episode?) => PodcastEpisode(podcast, episode),
    _ => null,
  };

  /// Each episode with its podcast.
  JoinedSelectStatement<HasResultSet, dynamic> _joinPodcasts() =>
      _db.select(_db.episodes).join([
        innerJoin(
          _db.podcasts,
          _db.podcasts.feedUrl.equalsExp(_db.episodes.feedUrl),
        ),
      ]);

  /// No description: it can be long, and there are many episodes.
  JoinedSelectStatement<HasResultSet, dynamic> _linkedEpisodes() {
    final linked = _db.selectOnly(_db.folderLinks)
      ..addColumns([_db.folderLinks.feedUrl]);
    final subscribed = _db.selectOnly(_db.subscriptions)
      ..addColumns([_db.subscriptions.feedUrl]);
    return _db.selectOnly(_db.episodes)
      ..addColumns([
        _db.episodes.audioUrl,
        _db.episodes.feedUrl,
        _db.episodes.guid,
        _db.episodes.mimeType,
        _db.episodes.publishedAt,
        _db.episodes.title,
      ])
      ..where(
        _db.episodes.feedUrl.isInQuery(linked) &
            _db.episodes.feedUrl.isInQuery(subscribed) &
            _db.episodes.removedAt.isNull(),
      );
  }

  Future<PodcastRow?> _row(String url) => (_db.select(
    _db.podcasts,
  )..where((p) => p.feedUrl.equals(url))).getSingleOrNull();
}

/// A read of [StoredFeeds.watch]: the feed, or nothing new ([same]).
class _Read {
  const _Read(this.feed) : same = false;
  const _Read.same() : feed = null, same = true;

  final PodcastFeed? feed;
  final bool same;
}
