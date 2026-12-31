import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';

import '../db/database.dart';
import '../models/episode.dart';
import '../models/ids.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';

/// The progress that the user sets by hand.
extension type const _Mark._(({bool completed, Duration position}) _value) {
  const _Mark({
    required bool completed,
    required Duration position,
  }) : this._((completed: completed, position: position));

  bool get completed {
    return _value.completed;
  }

  Duration get position {
    return _value.position;
  }
}

/// Within this much of the end, an episode counts as finished.
const finishedThreshold = Duration(seconds: 10);

/// How many episodes keep their progress, online and local together.
const maxHistoryEntries = 50000;

/// Below this, there's nothing worth resuming.
const minResumePosition = Duration(seconds: 5);

/// Persists [EpisodeProgress] entries by key.
abstract interface class ProgressStore {
  Future<Map<EpisodeKey, EpisodeProgress>> loadAll();
  Future<void> removeAll(Set<EpisodeKey> keys);

  Future<void> save(
    EpisodeKey key,
    EpisodeProgress progress,
  );

  /// Saves many entries at once.
  Future<void> saveAll(Map<EpisodeKey, EpisodeProgress> entries);
}

/// [ProgressStore] in the app database (`episode_progress` table).
class DatabaseProgressStore implements ProgressStore {
  DatabaseProgressStore(this._db);

  final AppDatabase _db;

  static EpisodeProgressEntriesCompanion _row(
    EpisodeKey key,
    EpisodeProgress p,
  ) {
    return EpisodeProgressEntriesCompanion.insert(
      durationMs: Value(p.duration?.inMilliseconds),
      episodeKey: key.value,
      finished: Value(p.completed),
      positionMs: p.position.inMilliseconds,
      updatedAtMs: p.updatedAt.millisecondsSinceEpoch,
    );
  }

  @override
  Future<Map<EpisodeKey, EpisodeProgress>> loadAll() async {
    final rows = await _db.select(_db.episodeProgressEntries).get();
    return {
      for (final row in rows)
        EpisodeKey.stored(row.episodeKey): EpisodeProgress(
          completed: row.finished,
          duration: switch (row.durationMs) {
            final int ms => Duration(milliseconds: ms),
            null => null,
          },
          position: Duration(milliseconds: row.positionMs),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAtMs, isUtc: true),
        ),
    };
  }

  @override
  Future<void> removeAll(Set<EpisodeKey> keys) async {
    if (keys.isEmpty) return;
    await (_db.delete(
      _db.episodeProgressEntries,
    )..where((e) => e.episodeKey.isIn({for (final key in keys) key.value}))).go();
  }

  @override
  Future<void> save(
    EpisodeKey key,
    EpisodeProgress progress,
  ) {
    return _db.into(_db.episodeProgressEntries).insertOnConflictUpdate(_row(key, progress));
  }

  /// Saves many entries in one transaction.
  @override
  Future<void> saveAll(Map<EpisodeKey, EpisodeProgress> entries) {
    return _db.batch((
      batch,
    ) {
      batch.insertAllOnConflictUpdate(
        _db.episodeProgressEntries,
        [
          for (final MapEntry(:key, :value) in entries.entries) _row(key, value),
        ],
      );
    });
  }
}

/// How far a listener got in one episode.
@immutable
class EpisodeProgress {
  const EpisodeProgress({
    required this.position,
    required this.updatedAt,
    this.completed = false,
    this.duration,
  });

  /// Stored "finished": set at the end or in the last [finishedThreshold],
  /// cleared when started again.
  final bool completed;

  final Duration? duration;
  final Duration position;
  final DateTime updatedAt;

  /// Fraction listened, between 0 and 1, when the duration is known.
  double? get fraction {
    if (isFinished) return 1;
    final total = duration?.inMilliseconds ?? 0;
    if (total == 0) return null;
    return (position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  @override
  int get hashCode {
    return Object.hash(position, duration, completed, updatedAt);
  }

  bool get isFinished {
    return completed;
  }

  /// Where to start playing again, or `null` to start from the beginning.
  Duration? get resumePosition {
    return isFinished || position < minResumePosition ? null : position;
  }

  /// Whether [position] is at the end of an episode lasting [duration].
  static bool reachedEnd({
    required Duration? duration,
    required Duration position,
  }) {
    return duration != null && duration > Duration.zero && position >= duration - finishedThreshold;
  }

  @override
  bool operator ==(Object other) {
    return other is EpisodeProgress &&
        other.position == position &&
        other.duration == duration &&
        other.completed == completed &&
        other.updatedAt == updatedAt;
  }
}

/// [ProgressStore] that keeps everything in memory (tests, previews).
class InMemoryProgressStore implements ProgressStore {
  InMemoryProgressStore([Map<EpisodeKey, EpisodeProgress>? initial]) : entries = {...?initial};

  final Map<EpisodeKey, EpisodeProgress> entries;

  @override
  Future<Map<EpisodeKey, EpisodeProgress>> loadAll() async {
    return {...entries};
  }

  @override
  Future<void> removeAll(Set<EpisodeKey> keys) async {
    entries.removeWhere((key, _) => keys.contains(key));
  }

  @override
  Future<void> save(
    EpisodeKey key,
    EpisodeProgress progress,
  ) async {
    entries[key] = progress;
  }

  @override
  Future<void> saveAll(Map<EpisodeKey, EpisodeProgress> entries) async {
    this.entries.addAll(entries);
  }
}

/// Listening progress of each episode, in memory for synchronous reads. At
/// most [maxEntries]: the oldest are forgotten.
class ListeningHistory extends ChangeNotifier {
  ListeningHistory(
    this._store, {
    DateTime Function()? clock,
    this.maxEntries = maxHistoryEntries,
  }) : assert(maxEntries > 0),
       _clock = clock ?? DateTime.now;

  final Map<EpisodeKey, EpisodeProgress> _entries = {};

  final int maxEntries;
  final DateTime Function() _clock;
  final ProgressStore _store;

  int get length {
    return _entries.length;
  }

  /// The episodes of [podcast] listened to the end, by guid.
  Set<EpisodeId> finishedGuidsOf(Podcast podcast) {
    return {
      for (final MapEntry(:key, :value) in _entries.entries)
        if (value.isFinished) ?key.idIn(podcast.feedUrl),
    };
  }

  /// Forgets every episode whose key matches [test], e.g. local files that were
  /// deleted. Returns how many were forgotten.
  Future<int> forgetWhere(bool Function(EpisodeKey key) test) async {
    final stale = {
      for (final key in _entries.keys)
        if (test(key)) key,
    };
    if (stale.isEmpty) return 0;
    _entries.removeWhere((key, _) => stale.contains(key));
    notifyListeners();
    await _store.removeAll(stale);
    return stale.length;
  }

  /// Loads saved progress. Call once at startup.
  Future<void> load() async {
    final saved = await _store.loadAll();
    // Anything recorded before loading finished is newer: keep it.
    for (final MapEntry(:key, :value) in saved.entries) {
      _entries.putIfAbsent(key, () => value);
    }
    // Also trims history saved before the limit existed.
    await _evictOldest();
    notifyListeners();
  }

  /// Marks [episodes] played in one write and one notification. The episode
  /// in the player goes through `Playback.markPlayed`.
  Future<void> markAllPlayed(
    Podcast podcast,
    Iterable<Episode> episodes,
  ) {
    return _recordAll(
      podcast,
      episodes,
      (item) => _Mark(completed: true, position: _endOf(item)),
    );
  }

  /// [episodes] of [podcast] back to unplayed, at once (see
  /// [markAllPlayed]).
  Future<void> markAllUnplayed(
    Podcast podcast,
    Iterable<Episode> episodes,
  ) {
    return _recordAll(
      podcast,
      episodes,
      (_) => _Mark(
        completed: false,
        position: Duration.zero,
      ),
    );
  }

  /// Marks [item] as listened to the end ("Played"), by hand.
  Future<void> markPlayed(PodcastEpisode item) {
    return record(
      item,
      completed: true,
      position: _endOf(item),
    );
  }

  /// Clears "Played": the episode starts over from the beginning.
  Future<void> markUnplayed(PodcastEpisode item) {
    return record(item, position: Duration.zero);
  }

  EpisodeProgress? progressOf(PodcastEpisode item) {
    return _entries[item.key];
  }

  /// Records how far playback got. The end, or the last [finishedThreshold],
  /// marks it finished; an earlier position clears that.
  Future<void> record(
    PodcastEpisode item, {
    required Duration position,
    bool completed = false,
    Duration? duration,
  }) async {
    final progress = _progress(
      item,
      completed: completed,
      duration: duration,
      position: position,
    );
    if (progress == null) return;
    _entries[item.key] = progress;
    notifyListeners();
    await _store.save(item.key, progress);
    await _evictOldest();
  }

  /// The end of [item], where "played" puts it. Zero when its length is not
  /// known.
  Duration _endOf(PodcastEpisode item) {
    return progressOf(item)?.duration ?? item.episode.duration ?? Duration.zero;
  }

  /// Forgets the oldest entries past [maxEntries]. Frees 1% more, so the sort
  /// does not run at each save (every 5 s while playing).
  Future<void> _evictOldest() async {
    if (_entries.length <= maxEntries) return;
    final excess = _entries.length - maxEntries + maxEntries ~/ 100;
    final oldest = (_entries.entries.toList()..sort((a, b) => a.value.updatedAt.compareTo(b.value.updatedAt)))
        .take(excess)
        .map((e) => e.key)
        .toSet();
    _entries.removeWhere((key, _) => oldest.contains(key));
    notifyListeners();
    await _store.removeAll(oldest);
  }

  /// The new progress of [item], or null when it wouldn't change.
  EpisodeProgress? _progress(
    PodcastEpisode item, {
    required Duration position,
    bool completed = false,
    Duration? duration,
  }) {
    final previous = _entries[item.key];
    final total = duration ?? previous?.duration ?? item.episode.duration;
    final progress = EpisodeProgress(
      completed: completed || EpisodeProgress.reachedEnd(duration: total, position: position),
      duration: total,
      position: position,
      updatedAt: _clock(),
    );
    if (previous != null &&
        previous.position == progress.position &&
        previous.completed == progress.completed &&
        previous.duration == progress.duration) {
      return null;
    }
    return progress;
  }

  Future<void> _recordAll(
    Podcast podcast,
    Iterable<Episode> episodes,
    _Mark Function(PodcastEpisode) target,
  ) async {
    final changed = <EpisodeKey, EpisodeProgress>{};
    for (final episode in episodes) {
      final item = PodcastEpisode(podcast, episode);
      final _Mark(:completed, :position) = target(item);
      final progress = _progress(
        item,
        completed: completed,
        position: position,
      );
      if (progress != null) changed[item.key] = progress;
    }
    if (changed.isEmpty) return;
    _entries.addAll(changed);
    notifyListeners();
    await _store.saveAll(changed);
    await _evictOldest();
  }
}
