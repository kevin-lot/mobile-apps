import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/itunes_search_client.dart';
import 'package:podkast/src/data/merged_directory.dart';
import 'package:podkast/src/data/podcast_index_client.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';

import '../support/fixtures.dart';

class _Search implements PodcastDirectory, PodcastSearch {
  _Search(
    this.results, {
    this.failure,
  });

  final SourceFailure? failure;
  final List<Podcast> results;

  @override
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max = 30,
  }) async {
    if (failure case final failure?) return Err(failure);
    return Ok(results);
  }

  @override
  Future<Result<List<Podcast>, SourceFailure>> trending({int max = 30}) async {
    return Ok(results);
  }
}

void main() {
  final popular = _podcast(
    feed: 'https://a.com/feed',
    itunesId: ItunesId(1),
    title: 'Popular',
  );
  final both = _podcast(
    feed: 'https://b.com/feed',
    itunesId: ItunesId(2),
    title: 'Both',
  );
  final bothIndexed = _podcast(
    feed: 'https://b.com/feed',
    id: PodcastIndexId(20),
    title: 'Both',
  );
  final sameFeed = _podcast(
    feed: 'http://C.com/feed/',
    itunesId: ItunesId(3),
    title: 'Same feed',
  );
  final sameFeedIndexed = _podcast(
    feed: 'https://c.com/feed',
    id: PodcastIndexId(30),
    title: 'Same feed',
  );
  final byId = _podcast(
    feed: 'https://d.com/old',
    itunesId: ItunesId(4),
    title: 'By id',
  );
  final byIdIndexed = _podcast(
    feed: 'https://d.com/new',
    id: PodcastIndexId(40),
    itunesId: ItunesId(4),
    title: 'By id',
  );
  final onlyIndexed = _podcast(
    feed: 'https://e.com/feed',
    id: PodcastIndexId(50),
    title: 'Only indexed',
  );

  test(
    "Apple's order first, then Podcast Index alone; duplicates once with "
    "Podcast Index's details and Apple's id",
    () {
      final merged = MergedDirectory.merge(
        apple: [popular, both, sameFeed, byId],
        index: [onlyIndexed, byIdIndexed, sameFeedIndexed, bothIndexed],
      );

      expect(
        merged.map((p) => p.title),
        [
          'Popular',
          'Both',
          'Same feed',
          'By id',
          'Only indexed',
        ],
      );
      expect(merged[1].id, 20);
      expect(merged[1].itunesId, 2);
      expect(
        merged[1].description,
        'From Podcast Index',
      );
      expect(
        merged[2].feedUrl,
        sameFeedIndexed.feedUrl,
      );
      expect(merged[2].itunesId, 3);
      expect(
        merged[0].foundBy,
        {DirectorySource.apple},
      );
      expect(
        merged[1].foundBy,
        {
          DirectorySource.apple,
          DirectorySource.podcastIndex,
        },
      );
      expect(
        merged[4].foundBy,
        {DirectorySource.podcastIndex},
      );
      // Matched by Apple id: Podcast Index's (newer) feed URL wins.
      expect(merged[3].feedUrl, byIdIndexed.feedUrl);
    },
  );

  test(
    'one source failing leaves the other',
    () async {
      final appleDown = MergedDirectory(
        apple: _Search(
          const [],
          failure: const BadStatus(StatusCode.forbidden),
        ),
        index: _Search([onlyIndexed]),
      );
      expect(
        valueOf(await appleDown.search('x')),
        isA<PartialResults>().having((r) => r.toList(), 'list', [onlyIndexed]),
      );

      final indexDown = MergedDirectory(
        apple: _Search([popular]),
        index: _Search(
          const [],
          failure: const BadStatus(StatusCode.unauthorized),
        ),
      );
      expect(
        valueOf(await indexDown.search('x')),
        isA<PartialResults>().having((r) => r.toList(), 'list', [popular]),
      );
    },
  );

  test(
    "both failing gives Podcast Index's failure",
    () async {
      final directory = MergedDirectory(
        apple: _Search(
          const [],
          failure: const BadStatus(StatusCode.forbidden),
        ),
        index: _Search(
          const [],
          failure: const BadStatus(StatusCode.unauthorized),
        ),
      );
      expect(
        failureOf(await directory.search('x')),
        isStatus(401),
      );
    },
  );

  test(
    'trending comes from Podcast Index',
    () async {
      final directory = MergedDirectory(
        apple: _Search([popular, both]),
        index: _Search([onlyIndexed]),
      );
      expect(
        valueOf(await directory.trending()),
        [onlyIndexed],
      );
    },
  );

  test(
    'titles with what was typed first, and a show only Podcast Index '
    "knows isn't pushed out by Apple's results",
    () async {
      final nova = _podcast(
        feed: 'https://nova.fr/feed',
        id: PodcastIndexId(1),
        title: 'La dernière',
      );
      final audiomeans = _podcast(
        feed: 'https://am.fr/f',
        itunesId: ItunesId(9),
        title: 'La dernière',
      );
      final apple = [
        _podcast(
          feed: 'https://a.fr/1',
          itunesId: ItunesId(10),
          title: 'La dernière plume',
        ),
        audiomeans,
        for (var i = 0; i < 30; i++)
          _podcast(
            feed: 'https://b.fr/$i',
            itunesId: ItunesId(20 + i),
            title: 'Un dernier disque $i',
          ),
      ];
      final directory = MergedDirectory(
        apple: _Search(apple),
        index: _Search([nova]),
      );

      final found = valueOf(await directory.search(' La Dernière', max: 30));

      expect(
        found.take(3).map((p) => p.feedUrl.toString()),
        [
          'https://a.fr/1',
          'https://am.fr/f',
          'https://nova.fr/feed',
        ],
      );
      expect(found, hasLength(33));
    },
  );
}

Podcast _podcast({
  required String feed,
  required String title,
  PodcastIndexId? id,
  ItunesId? itunesId,
}) {
  return Podcast(
    description: id == null ? null : 'From Podcast Index',
    feedUrl: FeedUrl(Uri.parse(feed)),
    foundBy: {id == null ? DirectorySource.apple : DirectorySource.podcastIndex},
    id: id,
    itunesId: itunesId,
    title: title,
  );
}
