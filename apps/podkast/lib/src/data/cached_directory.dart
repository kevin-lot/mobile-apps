import 'dart:async';

import '../models/podcast.dart';
import 'podcast_index_client.dart';

/// The [podcasts] that the directory gives, and when the app asked.
extension type const _Answer._(
  ({DateTime askedAt, Future<List<Podcast>> podcasts}) _value,
) {
  const _Answer({
    required DateTime askedAt,
    required Future<List<Podcast>> podcasts,
  }) : this._((askedAt: askedAt, podcasts: podcasts));

  DateTime get askedAt => _value.askedAt;

  Future<List<Podcast>> get podcasts => _value.podcasts;
}

/// Keeps directory answers a while, so going back or typing again does not
/// ask again. Failures and [PartialResults] are not kept.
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
  Future<List<Podcast>> search(String term, {int max = searchSize}) => _cached(
    'search:${term.trim().toLowerCase()}:$max',
    () => _inner.search(term, max: max),
  );

  @override
  Future<List<Podcast>> trending({int max = 30}) =>
      _cached('trending:$max', () => _inner.trending(max: max));

  Future<List<Podcast>> _cached(
    String key,
    Future<List<Podcast>> Function() load,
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
      future.then((podcasts) {
        if (podcasts is PartialResults) forget();
      }, onError: (Object _) => forget()),
    );
    return future;
  }
}
