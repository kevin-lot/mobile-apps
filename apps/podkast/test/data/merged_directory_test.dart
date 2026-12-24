import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/itunes_search_client.dart';
import 'package:podkast/src/data/merged_directory.dart';
import 'package:podkast/src/data/podcast_index_client.dart';
import 'package:podkast/src/models/podcast.dart';

class _Search implements PodcastDirectory, PodcastSearch {
  _Search(this.results, {this.error});

  final Object? error;
  final List<Podcast> results;

  @override
  Future<List<Podcast>> search(String term, {int max = 30}) async {
    if (error case final error?) throw error;
    return results;
  }

  @override
  Future<List<Podcast>> trending({int max = 30}) async => results;
}

void main() {
  final popular = _podcast('Popular', 'https://a.com/feed', itunesId: 1);
  final both = _podcast('Both', 'https://b.com/feed', itunesId: 2);
  final bothIndexed = _podcast('Both', 'https://b.com/feed', id: 20);
  final sameFeed = _podcast('Same feed', 'http://C.com/feed/', itunesId: 3);
  final sameFeedIndexed = _podcast('Same feed', 'https://c.com/feed', id: 30);
  final byId = _podcast('By id', 'https://d.com/old', itunesId: 4);
  final byIdIndexed = _podcast(
    'By id',
    'https://d.com/new',
    id: 40,
    itunesId: 4,
  );
  final onlyIndexed = _podcast('Only indexed', 'https://e.com/feed', id: 50);

  test("Apple's order first, then Podcast Index alone; duplicates once with "
      "Podcast Index's details and Apple's id", () {
    final merged = MergedDirectory.merge(
      apple: [popular, both, sameFeed, byId],
      index: [onlyIndexed, byIdIndexed, sameFeedIndexed, bothIndexed],
    );

    expect(merged.map((p) => p.title), [
      'Popular',
      'Both',
      'Same feed',
      'By id',
      'Only indexed',
    ]);
    expect(merged[1].id, 20);
    expect(merged[1].itunesId, 2);
    expect(merged[1].description, 'From Podcast Index');
    expect(merged[2].feedUrl, sameFeedIndexed.feedUrl);
    expect(merged[2].itunesId, 3);
    expect(merged[0].foundBy, {DirectorySource.apple});
    expect(merged[1].foundBy, {
      DirectorySource.apple,
      DirectorySource.podcastIndex,
    });
    expect(merged[4].foundBy, {DirectorySource.podcastIndex});
    // Matched by Apple id: Podcast Index's (newer) feed URL wins.
    expect(merged[3].feedUrl, byIdIndexed.feedUrl);
  });

  test('one source failing leaves the other', () async {
    final appleDown = MergedDirectory(
      apple: _Search(const [], error: Exception('403')),
      index: _Search([onlyIndexed]),
    );
    expect(
      await appleDown.search('x'),
      isA<PartialResults>().having((r) => r.toList(), 'list', [onlyIndexed]),
    );

    final indexDown = MergedDirectory(
      apple: _Search([popular]),
      index: _Search(const [], error: const PodcastIndexException('keys')),
    );
    expect(
      await indexDown.search('x'),
      isA<PartialResults>().having((r) => r.toList(), 'list', [popular]),
    );
  });

  test("both failing gives Podcast Index's error", () async {
    final directory = MergedDirectory(
      apple: _Search(const [], error: Exception('403')),
      index: _Search(const [], error: const PodcastIndexException('keys')),
    );
    await expectLater(
      directory.search('x'),
      throwsA(isA<PodcastIndexException>()),
    );
  });

  test('trending comes from Podcast Index', () async {
    final directory = MergedDirectory(
      apple: _Search([popular, both]),
      index: _Search([onlyIndexed]),
    );
    expect(await directory.trending(), [onlyIndexed]);
  });

  test('titles with what was typed first, and a show only Podcast Index '
      "knows isn't pushed out by Apple's results", () async {
    final nova = _podcast('La dernière', 'https://nova.fr/feed', id: 1);
    final audiomeans = _podcast('La dernière', 'https://am.fr/f', itunesId: 9);
    final apple = [
      _podcast('La dernière plume', 'https://a.fr/1', itunesId: 10),
      audiomeans,
      for (var i = 0; i < 30; i++)
        _podcast('Un dernier disque $i', 'https://b.fr/$i', itunesId: 20 + i),
    ];
    final directory = MergedDirectory(
      apple: _Search(apple),
      index: _Search([nova]),
    );

    final found = await directory.search(' La Dernière', max: 30);

    expect(found.take(3).map((p) => p.feedUrl.toString()), [
      'https://a.fr/1',
      'https://am.fr/f',
      'https://nova.fr/feed',
    ]);
    expect(found, hasLength(33));
  });
}

Podcast _podcast(String title, String feed, {int? id, int? itunesId}) =>
    Podcast(
      description: id == null ? null : 'From Podcast Index',
      feedUrl: Uri.parse(feed),
      foundBy: {
        id == null ? DirectorySource.apple : DirectorySource.podcastIndex,
      },
      id: id,
      itunesId: itunesId,
      title: title,
    );
