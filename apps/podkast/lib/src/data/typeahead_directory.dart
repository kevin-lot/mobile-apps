import '../models/podcast.dart';
import 'podcast_index_client.dart';

/// Search matches whole words, but while typing the last word is incomplete.
/// So it also searches without it (design/podkast/feature/search.md).
class TypeaheadDirectory implements PodcastDirectory {
  TypeaheadDirectory(this._inner);

  final PodcastDirectory _inner;

  static String _normalize(String text) => text.toLowerCase().trim();

  /// Words of [text], split on anything that isn't a letter or digit, so
  /// "n'est" gives "n" and "est".
  static Iterable<String> _words(String text) =>
      _normalize(text)
          .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
          .where((w) => w.isNotEmpty);

  @override
  Future<List<Podcast>> search(String term, {int max = searchSize}) async {
    final words = term.trim().split(RegExp(r'\s+'));
    // One word, or a trailing space: the last word is complete.
    if (words.length < 2 || term.endsWith(' ')) {
      return _inner.search(term, max: max);
    }

    final partial = _normalize(words.last);
    final head = words.sublist(0, words.length - 1).join(' ');
    // Future.wait, not a record's wait: the error comes as it is, not in
    // a ParallelWaitError.
    final [exact, broader] = await Future.wait([
      _inner.search(term, max: max),
      _inner.search(head, max: max),
    ]);

    final completions = broader.where(
      (p) =>
          _words('${p.title} ${p.author ?? ''}')
              .any((w) => w.startsWith(partial)),
    );

    final typed = _normalize(term);
    // The two searches can give the same show with two addresses.
    final exactIds = {for (final podcast in exact) ?podcast.itunesId};
    final seen = <Uri>{};
    final merged = [
      for (final podcast in exact)
        if (seen.add(podcast.feedUrl)) podcast,
      for (final podcast in completions)
        if (!exactIds.contains(podcast.itunesId) && seen.add(podcast.feedUrl))
          podcast,
    ];
    // Stable: titles containing what was typed first, then the rest.
    bool matches(Podcast p) => _normalize(p.title).contains(typed);
    return [...merged.where(matches), ...merged.where((p) => !matches(p))];
  }

  @override
  Future<List<Podcast>> trending({int max = 30}) => _inner.trending(max: max);
}
