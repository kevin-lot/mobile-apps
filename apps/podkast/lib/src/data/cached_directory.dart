import 'dart:async';

import 'package:shared_result/result.dart';

import '../models/podcast.dart';
import 'podcast_index_client.dart';
import 'source_failure.dart';

/// The [podcasts] that the directory gives, and when the app asked.
extension type const _Answer._(
  ({DateTime askedAt, Future<Result<List<Podcast>, SourceFailure>> podcasts}) _value,
) {
  const _Answer({
    required DateTime askedAt,
    required Future<Result<List<Podcast>, SourceFailure>> podcasts,
  }) : this._((askedAt: askedAt, podcasts: podcasts));

  DateTime get askedAt {
    return _value.askedAt;
  }

  Future<Result<List<Podcast>, SourceFailure>> get podcasts {
    return _value.podcasts;
  }
}

/// Keeps the answers of a search a while, so going back or typing again does
/// not ask again. Failures and [PartialResults] are not kept.
class CachedPodcastDirectory implements PodcastDirectory {
  CachedPodcastDirectory(
    this._inner, {
    DateTime Function()? clock,
    this.ttl = const Duration(minutes: 10),
  }) : _clock = clock ?? DateTime.now;

  final Map<String, _Answer> _entries = {};

  final Duration ttl;
  final DateTime Function() _clock;
  final PodcastDirectory _inner;

  @override
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max = searchSize,
  }) {
    return _cached(
      '${term.trim().toLowerCase()}:$max',
      () => _inner.search(term, max: max),
    );
  }

  /// Not kept here: `TrendingStore` keeps the list with its date, and a pull
  /// asks for a new one.
  @override
  Future<Result<List<Podcast>, SourceFailure>> trending({int max = 30}) {
    return _inner.trending(max: max);
  }

  Future<Result<List<Podcast>, SourceFailure>> _cached(
    String key,
    Future<Result<List<Podcast>, SourceFailure>> Function() load,
  ) {
    final now = _clock();
    final entry = _entries[key];
    if (entry != null && now.difference(entry.askedAt) < ttl) {
      return entry.podcasts;
    }

    final future = load();
    _entries[key] = _Answer(askedAt: now, podcasts: future);
    // Don't keep failures or partial results: the next call asks again.
    void forget() {
      if (identical(_entries[key]?.podcasts, future)) _entries.remove(key);
    }

    unawaited(
      future.then((result) {
        if (result case Err() || Ok(value: PartialResults())) forget();
      }),
    );
    return future;
  }
}
