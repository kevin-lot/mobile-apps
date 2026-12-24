import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/podcast.dart';
import 'itunes_search_client.dart';
import 'podcast_index_client.dart';

/// The [podcasts] of a search, or its [error].
extension type const _Outcome._(
  ({Object? error, List<Podcast> podcasts, StackTrace? stackTrace}) _value,
) {
  const _Outcome({
    required Object? error,
    required List<Podcast> podcasts,
    required StackTrace? stackTrace,
  }) : this._((error: error, podcasts: podcasts, stackTrace: stackTrace));

  Object? get error => _value.error;

  List<Podcast> get podcasts => _value.podcasts;

  StackTrace? get stackTrace => _value.stackTrace;
}

/// Searches Apple (popular first) and Podcast Index (more shows) together.
/// How the results merge: design/podkast/feature/search.md.
class MergedDirectory implements PodcastDirectory {
  MergedDirectory({required this._apple, required this._index});

  final PodcastSearch _apple;
  final PodcastDirectory _index;

  /// [apple]'s order, then the rest of [index]; duplicates once, with
  /// [index]'s details.
  @visibleForTesting
  static List<Podcast> merge({
    required List<Podcast> apple,
    required List<Podcast> index,
  }) {
    final byItunesId = {for (final p in index) ?p.itunesId: p};
    final byFeed = {for (final p in index) _feedKey(p.feedUrl): p};
    final used = <Podcast>{};
    final merged = <Podcast>[];
    final seen = <String>{};
    for (final podcast in apple) {
      final match =
          byItunesId[podcast.itunesId] ?? byFeed[_feedKey(podcast.feedUrl)];
      final chosen = match == null ? podcast : match.foundAlsoAs(podcast);
      if (match != null) used.add(match);
      if (seen.add(_feedKey(chosen.feedUrl))) merged.add(chosen);
    }
    for (final podcast in index) {
      if (used.contains(podcast)) continue;
      if (seen.add(_feedKey(podcast.feedUrl))) merged.add(podcast);
    }
    return merged;
  }

  /// The same feed, whatever the scheme, case of the host or trailing slash.
  static String _feedKey(Uri url) {
    final path = url.path.endsWith('/')
        ? url.path.substring(0, url.path.length - 1)
        : url.path;
    final query = url.hasQuery ? '?${url.query}' : '';
    return '${url.host.toLowerCase()}$path$query';
  }

  static Future<_Outcome> _settle(Future<List<Podcast>> search) => search.then(
    (podcasts) => _Outcome(error: null, podcasts: podcasts, stackTrace: null),
    onError: (Object error, StackTrace stackTrace) => _Outcome(
      error: error,
      podcasts: const <Podcast>[],
      stackTrace: stackTrace,
    ),
  );

  @override
  Future<List<Podcast>> search(String term, {int max = searchSize}) async {
    final index = _settle(_index.search(term, max: max));
    final apple = _settle(_apple.search(term, max: max));
    final (fromIndex, fromApple) = await (index, apple).wait;
    if (fromApple.error case final error?) {
      debugPrint('Apple search failed: $error');
    }
    if (fromIndex.error case final error? when fromApple.error != null) {
      Error.throwWithStackTrace(error, fromIndex.stackTrace!);
    }
    final merged = merge(apple: fromApple.podcasts, index: fromIndex.podcasts);
    final typed = term.trim().toLowerCase();
    bool matches(Podcast p) => p.title.toLowerCase().contains(typed);
    final results = [
      ...merged.where(matches),
      ...merged.where((p) => !matches(p)),
    ];
    final partial = fromIndex.error != null || fromApple.error != null;
    return partial ? PartialResults(results) : results;
  }

  @override
  Future<List<Podcast>> trending({int max = 30}) => _index.trending(max: max);
}
