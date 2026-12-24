import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../models/addresses.dart';
import '../models/podcast.dart';
import 'itunes_search_client.dart';
import 'podcast_index_client.dart';
import 'source_failure.dart';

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
  static String _feedKey(FeedUrl feedUrl) {
    final url = feedUrl.value;
    final path = url.path.endsWith('/')
        ? url.path.substring(0, url.path.length - 1)
        : url.path;
    final query = url.hasQuery ? '?${url.query}' : '';
    return '${url.host.toLowerCase()}$path$query';
  }

  /// The titles with what was typed first.
  static List<Podcast> _ranked(
    String term, {
    List<Podcast> apple = const [],
    List<Podcast> index = const [],
  }) {
    final merged = merge(apple: apple, index: index);
    final typed = term.trim().toLowerCase();
    bool matches(Podcast p) => p.title.toLowerCase().contains(typed);
    return [...merged.where(matches), ...merged.where((p) => !matches(p))];
  }

  @override
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max = searchSize,
  }) async {
    final results = await (
      _index.search(term, max: max),
      _apple.search(term, max: max),
    ).wait;
    switch (results) {
      case (Err(:final failure), Err(failure: final ofApple)):
        debugPrint('Apple search failed: $ofApple');
        return Err(failure);
      case (Err(:final failure), Ok(value: final apple)):
        debugPrint('Podcast Index search failed: $failure');
        return Ok(PartialResults(_ranked(term, apple: apple)));
      case (Ok(value: final index), Err(:final failure)):
        debugPrint('Apple search failed: $failure');
        return Ok(PartialResults(_ranked(term, index: index)));
      case (Ok(value: final index), Ok(value: final apple)):
        return Ok(_ranked(term, apple: apple, index: index));
    }
  }

  @override
  Future<Result<List<Podcast>, SourceFailure>> trending({int max = 30}) =>
      _index.trending(max: max);
}
