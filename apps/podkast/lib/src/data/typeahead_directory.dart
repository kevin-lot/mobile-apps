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
  Future<List<Podcast>> search(String term, {int max = 30}) async {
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
      _inner.search(head, max: max * 2),
    ]);

    final typed = _normalize(term);
    // Stable: titles containing what was typed first, then the rest.
    List<Podcast> typedFirst(List<Podcast> podcasts) {
      bool matches(Podcast p) => _normalize(p.title).contains(typed);
      return [
        ...podcasts.where(matches),
        ...podcasts.where((p) => !matches(p)),
      ];
    }

    final seen = <Uri>{};
    final found = [
      for (final podcast in exact)
        if (seen.add(podcast.feedUrl)) podcast,
    ];
    // The two searches can give the same show with two addresses.
    final foundIds = {for (final podcast in found) ?podcast.itunesId};
    final completions = [
      for (final podcast in broader)
        if (_words('${podcast.title} ${podcast.author ?? ''}')
            .any((w) => w.startsWith(partial)))
          if (!foundIds.contains(podcast.itunesId) && seen.add(podcast.feedUrl))
            podcast,
    ];
    // Only the completions stop at [max]: the end of [exact] has the shows
    // that only Podcast Index knows.
    return typedFirst([...found, ...typedFirst(completions).take(max)]);
  }

  @override
  Future<List<Podcast>> trending({int max = 30}) => _inner.trending(max: max);
}
