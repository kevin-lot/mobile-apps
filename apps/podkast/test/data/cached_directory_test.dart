import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/cached_directory.dart';
import 'package:podkast/src/data/podcast_index_client.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';

import '../support/fixtures.dart';

class _CountingDirectory implements PodcastDirectory {
  int searches = 0, trendings = 0;
  bool fail = false;

  /// One of the directories searched together failed.
  bool partial = false;

  @override
  Future<Result<List<Podcast>, SourceFailure>> search(
    String term, {
    int max = 30,
  }) async {
    searches++;
    if (fail) return Err(BadStatus(StatusCode(500)));
    final results = [
      Podcast(
        feedUrl: FeedUrl(Uri.parse('https://x.test/$term')),
        title: term,
      ),
    ];
    return Ok(partial ? PartialResults(results) : results);
  }

  @override
  Future<Result<List<Podcast>, SourceFailure>> trending({int max = 30}) async {
    trendings++;
    return const Ok([]);
  }
}

void main() {
  test(
    'reuses answers within the TTL, then asks again',
    () async {
      var now = DateTime(2026, 11, 25, 9);
      final inner = _CountingDirectory();
      final directory = CachedPodcastDirectory(inner, clock: () => now);

      valueOf(await directory.search('Dart'));
      valueOf(await directory.search(' dart ')); // Same query, normalised.
      expect(inner.searches, 1);

      now = now.add(const Duration(minutes: 11));
      valueOf(await directory.search('dart'));
      expect(inner.searches, 2);
    },
  );

  test(
    'asks for each trending list: its store has its own delay',
    () async {
      final inner = _CountingDirectory();
      final directory = CachedPodcastDirectory(inner);
      valueOf(await directory.trending());
      valueOf(await directory.trending());
      expect(inner.trendings, 2);
    },
  );

  test(
    'does not cache partial results: one source missing',
    () async {
      final inner = _CountingDirectory()..partial = true;
      final directory = CachedPodcastDirectory(inner);
      expect(
        valueOf(await directory.search('Dart')),
        hasLength(1),
      );
      inner.partial = false;
      valueOf(await directory.search('Dart'));
      valueOf(await directory.search('Dart'));
      // Asked again after the partial answer, then kept.
      expect(inner.searches, 2);
    },
  );

  test(
    'shares identical requests in flight',
    () async {
      final inner = _CountingDirectory();
      final directory = CachedPodcastDirectory(inner);
      (await Future.wait([directory.search('a'), directory.search('a')])).forEach(valueOf);
      expect(inner.searches, 1);
    },
  );

  test(
    'does not cache failures',
    () async {
      final inner = _CountingDirectory()..fail = true;
      final directory = CachedPodcastDirectory(inner);
      expect(
        failureOf(await directory.search('a')),
        isStatus(500),
      );
      inner.fail = false;
      expect(
        valueOf(await directory.search('a')),
        hasLength(1),
      );
      expect(inner.searches, 2);
    },
  );
}
