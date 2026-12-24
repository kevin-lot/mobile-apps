import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/cached_directory.dart';
import 'package:podkast/src/data/podcast_index_client.dart';
import 'package:podkast/src/models/podcast.dart';

class _CountingDirectory implements PodcastDirectory {
  int searches = 0, trendings = 0;
  bool fail = false;

  /// One of the directories searched together failed.
  bool partial = false;

  @override
  Future<List<Podcast>> search(String term, {int max = 30}) async {
    searches++;
    if (fail) throw const PodcastIndexException('down');
    final results = [
      Podcast(feedUrl: Uri.parse('https://x.test/$term'), title: term),
    ];
    return partial ? PartialResults(results) : results;
  }

  @override
  Future<List<Podcast>> trending({int max = 30}) async {
    trendings++;
    return const [];
  }
}

void main() {
  test('reuses answers within the TTL, then asks again', () async {
    var now = DateTime(2026, 11, 25, 9);
    final inner = _CountingDirectory();
    final directory = CachedPodcastDirectory(inner, clock: () => now);

    await directory.search('Dart');
    await directory.search(' dart '); // Same query, normalised.
    await directory.trending();
    await directory.trending();
    expect((inner.searches, inner.trendings), (1, 1));

    now = now.add(const Duration(minutes: 11));
    await directory.search('dart');
    expect(inner.searches, 2);
  });

  test('does not cache partial results: one source missing', () async {
    final inner = _CountingDirectory()..partial = true;
    final directory = CachedPodcastDirectory(inner);
    expect(await directory.search('Dart'), hasLength(1));
    inner.partial = false;
    await directory.search('Dart');
    await directory.search('Dart');
    // Asked again after the partial answer, then kept.
    expect(inner.searches, 2);
  });

  test('shares identical requests in flight', () async {
    final inner = _CountingDirectory();
    final directory = CachedPodcastDirectory(inner);
    await Future.wait([directory.search('a'), directory.search('a')]);
    expect(inner.searches, 1);
  });

  test('does not cache failures', () async {
    final inner = _CountingDirectory()..fail = true;
    final directory = CachedPodcastDirectory(inner);
    await expectLater(
      directory.search('a'),
      throwsA(isA<PodcastIndexException>()),
    );
    inner.fail = false;
    expect(await directory.search('a'), hasLength(1));
    expect(inner.searches, 2);
  });
}
