import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/local/local_scanner.dart';

import '../support/fake_folder.dart';
import '../support/id3.dart';

final _cover = File('test/fixtures/cover.png');
final _tagged = File('test/fixtures/tagged.mp3');
final _untagged = File('test/fixtures/untagged.mp3');

void main() {
  late Directory temp;
  late String root;
  late String cache;

  void put(File source, String relativePath) {
    final target = File('$root/$relativePath');
    target.parent.createSync(recursive: true);
    source.copySync(target.path);
  }

  setUp(() {
    temp = Directory.systemTemp.createTempSync('podkast_scan_');
    root = '${temp.path}/Podcasts';
    cache = '${temp.path}/cache';
    Directory(root).createSync();
  });

  tearDown(() => temp.deleteSync(recursive: true));

  test('groups subfolders into shows and root files into Local files', () {
    put(_untagged, 'Zebra Talk/ep1.mp3');
    put(_untagged, 'alpha cast/ep1.mp3');
    put(_untagged, 'loose.mp3');
    Directory('$root/Empty').createSync();
    File('$root/Empty/notes.txt').writeAsStringSync('not audio');

    final shows = scanAllSync(root, artworkCachePath: cache);

    expect(shows.map((s) => s.podcast.title), [
      'alpha cast',
      looseFilesTitle,
      'Zebra Talk',
    ]);
    final loose = shows[1];
    expect(loose.podcast.feedUrl, Uri.directory(root));
    expect(loose.episodes.single.title, 'loose');
  });

  test('reads tags, with file names as fallback', () {
    put(_tagged, 'Show/tagged.mp3');
    put(_untagged, 'Show/Plain name.mp3');

    final show = scanShowSync(Directory('$root/Show'), artworkCachePath: cache);
    final byTitle = {for (final e in show.episodes) e.title: e};

    final tagged = byTitle['Tagged episode']!;
    expect(tagged.audioUrl, Uri.file('$root/Show/tagged.mp3'));
    expect(tagged.guid, '$root/Show/tagged.mp3');
    expect(tagged.mimeType, 'audio/mpeg');
    expect(tagged.duration!.inMilliseconds, closeTo(3000, 100));
    expect(tagged.sizeInBytes, _tagged.lengthSync());
    // Embedded cover extracted to the cache.
    expect(tagged.imageUrl!.toFilePath(), startsWith(cache));
    expect(
      File.fromUri(tagged.imageUrl!).readAsBytesSync(),
      _cover.readAsBytesSync(),
    );
    // No date in the tags.
    expect(tagged.publishedAt, isNull);

    final plain = byTitle['Plain name']!;
    expect(plain.imageUrl, isNull);

    expect(show.podcast.title, 'Show');
    expect(show.podcast.author, 'Jane Doe');
    expect(show.podcast.feedUrl, Uri.directory('$root/Show'));
    // No cover file in the folder: the embedded cover represents the show.
    expect(show.podcast.artworkUrl, tagged.imageUrl);
  });

  test('a saved podcast\'s file names give the date and title, when tags '
      "don't", () {
    put(_untagged, 'Saved/2026-11-25 - The last one.mp3');

    final episode = scanAllSync(
      root,
      artworkCachePath: cache,
    ).single.files.single.episode;

    expect(episode.title, 'The last one');
    expect(episode.publishedAt, DateTime(2026, 11, 25));
  });

  group('the date of the tags', () {
    void putDated(String path, Map<String, String> frames) {
      File('$root/$path')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync([
          ...id3Tag(4, frames),
          ..._untagged.readAsBytesSync(),
        ]);
    }

    test('sorts the episodes, whatever the file names', () {
      putDated('Show/a.mp3', {'TDRC': '2024-03-10', 'TIT2': 'March'});
      putDated('Show/b.mp3', {'TDRC': '2023', 'TIT2': 'Year 2023'});
      putDated('Show/c.mp3', {'TDRC': '2024-01-20', 'TIT2': 'January'});
      putDated('Show/d.mp3', {'TDRC': '2025', 'TIT2': 'Year 2025'});
      put(_untagged, 'Show/e.mp3');

      final show = scanShowSync(
        Directory('$root/Show'),
        artworkCachePath: cache,
      );

      expect(show.episodes.map((e) => e.title), [
        'Year 2025',
        'March',
        'January',
        'Year 2023',
        'e',
      ]);
    });

    test('a year alone: the full date of the file name wins', () {
      putDated('Show/2026-11-25 - One.mp3', {'TDRC': '2026'});
      putDated('Show/2026-11-25 - Two.mp3', {'TDRC': '2026-11-26'});

      final show = scanShowSync(
        Directory('$root/Show'),
        artworkCachePath: cache,
      );

      expect(show.episodes.map((e) => (e.title, e.publishedAt)), [
        ('Two', DateTime(2026, 11, 26)),
        ('One', DateTime(2026, 11, 25)),
      ]);
    });
  });

  test('computes MP3 durations from the frame headers', () {
    // audio_metadata_reader reads this 8 s file as about 4.6 s.
    put(File('test/fixtures/durations/cbr32_info.mp3'), 'Show/low.mp3');

    final show = scanShowSync(Directory('$root/Show'), artworkCachePath: cache);

    expect(show.episodes.single.duration, const Duration(seconds: 8));
  });

  test('prefers a cover image in the folder', () {
    put(_tagged, 'Show/ep.mp3');
    put(_cover, 'Show/Cover.PNG');

    final show = scanShowSync(Directory('$root/Show'), artworkCachePath: cache);

    expect(show.podcast.artworkUrl, Uri.file('$root/Show/Cover.PNG'));
  });

  group('the images that only the access to the folder shows', () {
    late FakeFolderAccess folder;

    LocalScanner scanner() =>
        LocalScanner(artworkCachePath: cache, folder: folder);

    setUp(() {
      folder = FakeFolderAccess();
      put(_tagged, 'Show/ep.mp3');
    });

    test('are covers, in the order of their names', () async {
      folder.files['$root/Show/front.jpg'] = [1];
      folder.files['$root/Show/Cover.JPG'] = [2];
      folder.files['$root/Show/notes.jpg'] = [3];
      final cover = FakeFolderAccess.urlOf('$root/Show/Cover.JPG');

      final [show] = await scanner().scanAll(root);
      expect(show.podcast.artworkUrl, cover);
      final alone = await scanner().scanShow(root, '$root/Show/');
      expect(alone.podcast.artworkUrl, cover);
    });

    test('the cover of one folder is not the one of another', () async {
      put(_untagged, 'Other/ep.mp3');
      put(_untagged, 'loose.mp3');
      folder.files['$root/Show/cover.jpg'] = [1];
      folder.files['$root/cover.jpg'] = [2];

      final shows = await scanner().scanAll(root);
      expect(
        {for (final s in shows) s.podcast.title: s.podcast.artworkUrl},
        {
          looseFilesTitle: FakeFolderAccess.urlOf('$root/cover.jpg'),
          'Other': null,
          'Show': FakeFolderAccess.urlOf('$root/Show/cover.jpg'),
        },
      );
    });

    test('without the access: the cover of the tags', () async {
      folder
        ..files['$root/Show/cover.jpg'] = [1]
        ..granted = false;

      final [show] = await scanner().scanAll(root);
      expect(show.podcast.artworkUrl, show.episodes.single.imageUrl);
      expect(show.podcast.artworkUrl, isNotNull);
    });
  });

  test('includes nested folders, skips hidden and non-audio files', () {
    put(_untagged, 'Show/ep2.mp3');
    put(_untagged, 'Show/Season 1/ep1.mp3');
    put(_untagged, 'Show/.trashed-ep0.mp3');
    put(_untagged, 'Show/notes.txt');

    final show = scanShowSync(Directory('$root/Show'), artworkCachePath: cache);

    expect(show.episodes.map((e) => e.title), ['ep2', 'ep1']);
  });

  test('sorts undated episodes by file name, last first', () {
    for (final name in ['ep9', 'ep10', 'ep1', 'ep2']) {
      put(_untagged, 'Show/$name.mp3');
    }

    final show = scanShowSync(Directory('$root/Show'), artworkCachePath: cache);

    expect(show.episodes.map((e) => e.title), ['ep10', 'ep9', 'ep2', 'ep1']);
  });

  test('reports a missing folder', () {
    expect(
      () => scanAllSync('$root/nope', artworkCachePath: cache),
      throwsA(isA<LocalFolderMissing>()),
    );
  });

  test('scans in a background isolate', () async {
    put(_untagged, 'Show/ep1.mp3');
    final scanner = LocalScanner(artworkCachePath: cache);

    final shows = await scanner.scanAll('$root/');
    expect(shows.single.podcast.title, 'Show');

    final show = await scanner.scanShow(root, '$root/Show');
    expect(show.episodes.single.title, 'ep1');
    final looseOnly = await scanner.scanShow(root, root);
    expect(looseOnly.episodes, isEmpty);
  });

  group('incremental', () {
    test('reuses unchanged files, reads new and changed ones', () {
      put(_tagged, 'Show/tagged.mp3');
      put(_untagged, 'Show/plain.mp3');
      final first = scanShowSync(
        Directory('$root/Show'),
        artworkCachePath: cache,
      );
      expect(first.filesRead, 2);
      final known = {for (final file in first.files) file.path: file};

      final again = scanShowSync(
        Directory('$root/Show'),
        artworkCachePath: cache,
        known: known,
      );
      expect(again.filesRead, 0);
      expect(again.episodes, first.episodes);
      // The author comes from the stored artists.
      expect(again.podcast.author, 'Jane Doe');

      put(_untagged, 'Show/new.mp3');
      File('$root/Show/plain.mp3').setLastModifiedSync(DateTime(2030));
      final changed = scanShowSync(
        Directory('$root/Show'),
        artworkCachePath: cache,
        known: known,
      );
      expect(changed.filesRead, 2);
      expect(changed.files, hasLength(3));
    });

    test('a file read earlier but gone is not listed', () {
      put(_untagged, 'Show/a.mp3');
      put(_untagged, 'Show/b.mp3');
      final first = scanShowSync(
        Directory('$root/Show'),
        artworkCachePath: cache,
      );
      File('$root/Show/b.mp3').deleteSync();

      final again = scanShowSync(
        Directory('$root/Show'),
        artworkCachePath: cache,
        known: {for (final file in first.files) file.path: file},
      );

      expect(again.episodes.map((e) => e.title), ['a']);
      expect(again.filesRead, 0);
    });
  });

  test('a full scan deletes the covers no file uses', () {
    put(_tagged, 'Show/tagged.mp3');
    final first = scanAllSync(root, artworkCachePath: cache);
    final oldCover = File.fromUri(first.single.episodes.single.imageUrl!);
    final old = DateTime.now().subtract(const Duration(hours: 1));
    oldCover.setLastModifiedSync(old);
    // An unused cover, and one written by a scan running at the same time.
    File('$cache/unused.jpg')
      ..writeAsBytesSync([1])
      ..setLastModifiedSync(old);
    File('$cache/just-written.jpg').writeAsBytesSync([2]);

    // The file changed: it gets a new cover.
    File('$root/Show/tagged.mp3').setLastModifiedSync(DateTime(2030));
    final again = scanAllSync(root, artworkCachePath: cache);

    final newCover = File.fromUri(again.single.episodes.single.imageUrl!);
    final left = Directory(cache).listSync().map((f) => f.path).toSet();
    expect(left, {newCover.path, '$cache/just-written.jpg'});
    expect(oldCover.existsSync(), isFalse);
  });

  test('compareNatural orders numbers by value', () {
    final names = ['ep10', 'Ep2', 'ep1', 'ep2b', 'intro'];
    expect(names..sort(compareNatural), [
      'ep1',
      'Ep2',
      'ep2b',
      'ep10',
      'intro',
    ]);
  });
}
