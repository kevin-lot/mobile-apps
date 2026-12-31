import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/podcast_index_client.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/data/typeahead_directory.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';

import '../support/fixtures.dart';

final _catalog = [
  _p("On n'est pas tout·e seul·e"),
  _p("Un point, c'est tout !"),
  _p('Tout est nul'),
  _p('Tout est dit'),
  _p('Tout est relatif', author: 'Numa'),
];

/// Like Podcast Index: every query word must be a whole word of the title
/// or author.
class _WholeWordDirectory implements PodcastDirectory {
  final queries = <String>[];
  final sizes = <int>[];

  /// The answers by query; the other queries search the catalog.
  Map<String, List<Podcast>> results = const {};

  /// What every search gives, when set.
  SourceFailure? failure;

  static Set<String> _words(String s) {
    return s.toLowerCase().split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)).where((w) => w.isNotEmpty).toSet();
  }

  @override
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max = searchSize,
  }) async {
    queries.add(term);
    sizes.add(max);
    if (failure case final failure?) return Err(failure);
    if (results[term] case final found?) return Ok(found);
    final wanted = _words(term);
    return Ok(
      _catalog.where((p) => _words('${p.title} ${p.author ?? ''}').containsAll(wanted)).take(max).toList(),
    );
  }

  @override
  Future<Result<List<Podcast>, SourceFailure>> trending({int max = 30}) async {
    return const Ok([]);
  }
}

void main() {
  late _WholeWordDirectory inner;
  late TypeaheadDirectory directory;

  setUp(() {
    inner = _WholeWordDirectory();
    directory = TypeaheadDirectory(inner);
  });

  Future<List<String>> titles(String q) async {
    return valueOf(await directory.search(q)).map((p) => p.title).toList();
  }

  test(
    'the plain engine misses a half-typed last word',
    () async {
      expect(
        valueOf(await inner.search('tout est n')).map((p) => p.title),
        [
          "On n'est pas tout·e seul·e",
        ],
      );
      expect(
        valueOf(await inner.search('tout est nu')),
        isEmpty,
      );
    },
  );

  test(
    'completes the last word, typed text first',
    () async {
      expect(
        (await titles('tout est n')).first,
        'Tout est nul',
      );
      expect(
        await titles('tout est nu'),
        ['Tout est nul', 'Tout est relatif'],
      );
      expect(
        await titles('tout est nul'),
        ['Tout est nul'],
      );
      expect(
        await titles('Tout Est D'),
        ['Tout est dit'],
      );
    },
  );

  test(
    'also completes on the author',
    () async {
      expect(
        await titles('tout est num'),
        ['Tout est relatif'],
      );
    },
  );

  test(
    'single words go straight through',
    () async {
      valueOf(await directory.search('tout'));
      expect(inner.queries, ['tout']);
    },
  );

  test(
    'a failed search keeps its failure, for the screen',
    () async {
      inner.failure = const BadStatus(StatusCode.unauthorized);

      expect(
        failureOf(await directory.search('tout est')),
        isStatus(401),
      );
    },
  );

  test(
    'keeps each result of the two searches, typed text first',
    () async {
      inner.results = {
        'tout est nu': [for (var i = 0; i < 120; i++) _p('Full $i')],
        'tout est': [
          for (var i = 0; i < 119; i++) _p('Show $i', author: 'Numa'),
          _p('Tout est nul'),
        ],
      };
      final found = await titles('tout est nu');
      expect(found, hasLength(240));
      expect(
        found.take(2),
        ['Tout est nul', 'Full 0'],
      );
      expect(found.last, 'Show 118');
    },
  );

  test(
    'a show with the same Apple id shows once',
    () async {
      Podcast show(String feedUrl) {
        return Podcast(
          feedUrl: FeedUrl(Uri.parse(feedUrl)),
          itunesId: ItunesId(7),
          title: 'Tout est nul',
        );
      }

      final fromApple = show('http://x.test/nul');
      inner.results = {
        'tout est nu': [fromApple],
        'tout est': [show('https://x.test/nul')],
      };
      expect(
        valueOf(await directory.search('tout est nu')),
        [fromApple],
      );
    },
  );

  test(
    'a show with no Apple id shows once, with http and https',
    () async {
      Podcast show(String feed) {
        return Podcast(
          feedUrl: FeedUrl(Uri.parse(feed)),
          title: 'Tout est',
        );
      }

      inner.results = {
        'tout es': [show('https://x.example/feed')],
        'tout': [show('http://x.example/feed/'), show('https://x.example/other')],
      };
      final found = valueOf(await directory.search('tout es'));
      expect(
        found.map((p) => '${p.feedUrl}'),
        [
          'https://x.example/feed',
          'https://x.example/other',
        ],
      );
    },
  );

  test(
    'asks for the query and for it without the last word',
    () async {
      valueOf(await directory.search('tout est nu'));
      expect(
        inner.queries,
        unorderedEquals(['tout est nu', 'tout est']),
      );
      // The same size: the cache has the answer when the user stopped there.
      expect(inner.sizes, [searchSize, searchSize]);
    },
  );
}

Podcast _p(
  String title, {
  String? author,
}) {
  return Podcast(
    author: author,
    feedUrl: FeedUrl(
      Uri.parse(
        'https://x.test/${Uri.encodeComponent(title)}',
      ),
    ),
    title: title,
  );
}
