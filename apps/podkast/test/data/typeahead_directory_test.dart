import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/podcast_index_client.dart';
import 'package:podkast/src/data/typeahead_directory.dart';
import 'package:podkast/src/models/podcast.dart';

final _catalog = [
  _p("On n'est pas tout·e seul·e"),
  _p("Un point, c'est tout !"),
  _p('Tout est nul'),
  _p('Tout est dit'),
  _p('Tout est relatif', author: 'Numa'),
];

void main() {
  late _WholeWordDirectory inner;
  late TypeaheadDirectory directory;

  setUp(() {
    inner = _WholeWordDirectory();
    directory = TypeaheadDirectory(inner);
  });

  Future<List<String>> titles(String q) async =>
      (await directory.search(q)).map((p) => p.title).toList();

  test('the plain engine misses a half-typed last word', () async {
    expect((await inner.search('tout est n')).map((p) => p.title), [
      "On n'est pas tout·e seul·e",
    ]);
    expect(await inner.search('tout est nu'), isEmpty);
  });

  test('completes the last word, typed text first', () async {
    expect((await titles('tout est n')).first, 'Tout est nul');
    expect(await titles('tout est nu'), ['Tout est nul', 'Tout est relatif']);
    expect(await titles('tout est nul'), ['Tout est nul']);
    expect(await titles('Tout Est D'), ['Tout est dit']);
  });

  test('also completes on the author', () async {
    expect(await titles('tout est num'), ['Tout est relatif']);
  });

  test('single words go straight through', () async {
    await directory.search('tout');
    expect(inner.queries, ['tout']);
  });

  test('a failed search keeps its error, for the screen', () async {
    inner.error = const PodcastIndexException('down', statusCode: 401);

    await expectLater(
      directory.search('tout est'),
      throwsA(isA<PodcastIndexException>()),
    );
  });

  test('keeps each result of the full search, past the limit', () async {
    // As MergedDirectory: Apple gives `max` shows, then Podcast Index its own.
    inner.results = {
      'tout est nul': [
        for (var i = 0; i < 30; i++) _p('Apple $i'),
        _p('Only in Podcast Index'),
      ],
    };
    final found = await titles('tout est nul');
    expect(found, hasLength(32));
    expect(found.first, 'Tout est nul');
    expect(found.last, 'Only in Podcast Index');
  });

  test('adds at most `max` results for the half-typed word, typed text '
      'first', () async {
    inner.results = {
      'tout est nu': [_p('Full search')],
      'tout est': [
        for (var i = 0; i < 40; i++) _p('Show $i', author: 'Numa'),
        _p('Tout est nul'),
      ],
    };
    final found = await titles('tout est nu');
    expect(found, hasLength(31));
    expect(found.take(2), ['Tout est nul', 'Full search']);
  });

  test('a show with the same Apple id shows once', () async {
    Podcast show(String feedUrl) => Podcast(
      feedUrl: Uri.parse(feedUrl),
      itunesId: 7,
      title: 'Tout est nul',
    );
    final fromApple = show('http://x.test/nul');
    inner.results = {
      'tout est nu': [fromApple],
      'tout est': [show('https://x.test/nul')],
    };
    expect(await directory.search('tout est nu'), [fromApple]);
  });

  test('asks for the query and for it without the last word', () async {
    await directory.search('tout est nu');
    expect(inner.queries, unorderedEquals(['tout est nu', 'tout est']));
  });
}

Podcast _p(String title, {String? author}) => Podcast(
  author: author,
  feedUrl: Uri.parse('https://x.test/${Uri.encodeComponent(title)}'),
  title: title,
);

/// Like Podcast Index: every query word must be a whole word of the title
/// or author.
class _WholeWordDirectory implements PodcastDirectory {
  final queries = <String>[];

  /// The answers by query; the other queries search the catalog.
  Map<String, List<Podcast>> results = const {};

  /// What every search throws, when set.
  Object? error;

  static Set<String> _words(String s) => s
      .toLowerCase()
      .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
      .where((w) => w.isNotEmpty)
      .toSet();

  @override
  Future<List<Podcast>> search(String term, {int max = 30}) async {
    queries.add(term);
    if (error case final error?) throw error;
    if (results[term] case final found?) return found;
    final wanted = _words(term);
    return _catalog
        .where(
          (p) => _words('${p.title} ${p.author ?? ''}').containsAll(wanted),
        )
        .take(max)
        .toList();
  }

  @override
  Future<List<Podcast>> trending({int max = 30}) async => const [];
}
