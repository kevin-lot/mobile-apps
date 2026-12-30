import 'package:shared_result/result.dart';

import '../models/podcast.dart';
import 'podcast_index_client.dart';
import 'source_failure.dart';

/// Search matches whole words, but while typing the last word is incomplete.
/// So it also searches without it (design/podkast/feature/search.md).
class TypeaheadDirectory implements PodcastDirectory {
  TypeaheadDirectory(this._inner);

  final PodcastDirectory _inner;

  /// [exact], and the podcasts of [broader] with a word that starts as
  /// [partial].
  static List<Podcast> _completed({
    required List<Podcast> broader,
    required List<Podcast> exact,
    required String partial,
    required String term,
  }) {
    final completions = broader.where(
      (p) =>
          _words('${p.title} ${p.author ?? ''}')
              .any((w) => w.startsWith(partial)),
    );

    final typed = _normalize(term);
    // The two searches can give the same show with two addresses.
    final exactIds = {for (final podcast in exact) ?podcast.itunesId};
    final seen = <String>{};
    final merged = [
      for (final podcast in exact)
        if (seen.add(podcast.feedUrl.sameFeedKey)) podcast,
      for (final podcast in completions)
        if (!exactIds.contains(podcast.itunesId) &&
            seen.add(podcast.feedUrl.sameFeedKey))
          podcast,
    ];
    // Stable: titles containing what was typed first, then the rest.
    bool matches(Podcast p) => _normalize(p.title).contains(typed);
    return [...merged.where(matches), ...merged.where((p) => !matches(p))];
  }

  static String _normalize(String text) => text.toLowerCase().trim();

  /// Words of [text], split on anything that isn't a letter or digit, so
  /// "n'est" gives "n" and "est".
  static Iterable<String> _words(String text) =>
      _normalize(text)
          .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
          .where((w) => w.isNotEmpty);

  @override
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max = searchSize,
  }) async {
    final words = term.trim().split(RegExp(r'\s+'));
    // One word, or a trailing space: the last word is complete.
    if (words.length < 2 || term.endsWith(' ')) {
      return _inner.search(term, max: max);
    }

    final partial = _normalize(words.last);
    final head = words.sublist(0, words.length - 1).join(' ');
    final (exact, broader) = await (
      _inner.search(term, max: max),
      _inner.search(head, max: max),
    ).wait;
    return exact.andThen(
      (exact) => broader.map(
        (broader) => _completed(
          broader: broader,
          exact: exact,
          partial: partial,
          term: term,
        ),
      ),
    );
  }

  @override
  Future<Result<List<Podcast>, SourceFailure>> trending({int max = 30}) =>
      _inner.trending(max: max);
}
