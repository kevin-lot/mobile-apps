import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/local/folder_failure.dart';
import 'package:podkast/src/local/local_scanner.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:shared_result/testing.dart';

import '../support/fake_folder.dart';
import '../support/id3.dart';

final _cover = File('test/fixtures/cover.png');
final _tagged = File('test/fixtures/tagged.mp3');
final _untagged = File('test/fixtures/untagged.mp3');

void main() {
  late Directory temp;
  late String root;
  late String cache;
  late FakeFolderAccess folder;

  void put(
    File source,
    String relativePath,
  ) {
    final target = File('$root/$relativePath');
    target.parent.createSync(recursive: true);
    source.copySync(target.path);
  }

  LocalScanner scanner({
    int batch = 20,
    Directory? savedCovers,
  }) {
    return LocalScanner(
      artworkCache: Directory(cache),
      batch: batch,
      folder: folder,
      savedCovers: savedCovers,
    );
  }

  Future<ScannedShow> scanShow(
    String name, {
    KnownFiles known = const KnownFiles.none(),
  }) async {
    return valueOf(
      await scanner().scanShow(
        RootFolder(root),
        ShowFolder('$root/$name'),
        known: known,
      ),
    );
  }

  setUp(() {
    folder = FakeFolderAccess();
    temp = Directory.systemTemp.createTempSync('podkast_scan_');
    root = '${temp.path}/Podcasts';
    cache = '${temp.path}/cache';
    Directory(root).createSync();
  });

  tearDown(() => temp.deleteSync(recursive: true));

  test(
    'groups subfolders into shows and root files into Local files',
    () async {
      put(_untagged, 'Zebra Talk/ep1.mp3');
      put(_untagged, 'alpha cast/ep1.mp3');
      put(_untagged, 'loose.mp3');
      Directory('$root/Empty').createSync();
      File('$root/Empty/notes.txt').writeAsStringSync('not audio');

      final shows = valueOf(await scanner().scanAll(RootFolder(root)));

      expect(
        shows.map((s) => s.podcast.title),
        [
          'alpha cast',
          looseFilesTitle,
          'Zebra Talk',
        ],
      );
      final loose = shows[1];
      expect(
        loose.podcast.feedUrl,
        Uri.directory(root),
      );
      expect(loose.episodes.single.title, 'loose');
    },
  );

  test(
    'reads tags, with file names as fallback',
    () async {
      put(_tagged, 'Show/tagged.mp3');
      put(_untagged, 'Show/Plain name.mp3');

      final show = await scanShow('Show');
      final byTitle = {for (final e in show.episodes) e.title: e};

      final tagged = byTitle['Tagged episode'];
      expect(
        tagged?.audioUrl,
        Uri.file('$root/Show/tagged.mp3'),
      );
      expect(tagged?.guid, '$root/Show/tagged.mp3');
      expect(tagged?.mimeType, 'audio/mpeg');
      expect(
        tagged?.duration?.inMilliseconds,
        closeTo(3000, 100),
      );
      expect(
        tagged?.sizeInBytes,
        _tagged.lengthSync(),
      );
      // Embedded cover extracted to the cache.
      expect(
        tagged?.imageUrl?.value.toFilePath(),
        startsWith(cache),
      );
      expect(
        _coverOf(tagged).readAsBytesSync(),
        _cover.readAsBytesSync(),
      );
      // No date in the tags.
      expect(tagged?.publishedAt, isNull);

      final plain = byTitle['Plain name'];
      expect(plain, isNotNull);
      expect(plain?.imageUrl, isNull);

      expect(show.podcast.title, 'Show');
      expect(show.podcast.author, 'Jane Doe');
      expect(
        show.podcast.feedUrl,
        Uri.directory('$root/Show'),
      );
      // No cover file in the folder: the embedded cover represents the show.
      expect(
        show.podcast.artworkUrl,
        tagged?.imageUrl,
      );
    },
  );

  test(
    'a saved podcast\'s file names give the date and title, when tags '
    "don't",
    () async {
      put(
        _untagged,
        'Saved/2026-11-25 - The last one.mp3',
      );

      final [show] = valueOf(await scanner().scanAll(RootFolder(root)));
      final episode = show.files.single.episode;

      expect(episode.title, 'The last one');
      expect(
        episode.publishedAt,
        DateTime(2026, 11, 25),
      );
    },
  );

  group(
    'the date of the tags',
    () {
      void putDated(
        String path,
        Map<String, String> frames,
      ) {
        File('$root/$path')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync([
            ...id3Tag(4, frames),
            ..._untagged.readAsBytesSync(),
          ]);
      }

      test(
        'sorts the episodes, whatever the file names',
        () async {
          putDated(
            'Show/a.mp3',
            {'TDRC': '2024-03-10', 'TIT2': 'March'},
          );
          putDated(
            'Show/b.mp3',
            {'TDRC': '2023', 'TIT2': 'Year 2023'},
          );
          putDated(
            'Show/c.mp3',
            {'TDRC': '2024-01-20', 'TIT2': 'January'},
          );
          putDated(
            'Show/d.mp3',
            {'TDRC': '2025', 'TIT2': 'Year 2025'},
          );
          put(_untagged, 'Show/e.mp3');

          final show = await scanShow('Show');

          expect(
            show.episodes.map((e) => e.title),
            [
              'Year 2025',
              'March',
              'January',
              'Year 2023',
              'e',
            ],
          );
        },
      );

      test(
        'a year alone: the full date of the file name wins',
        () async {
          putDated(
            'Show/2026-11-25 - One.mp3',
            {'TDRC': '2026'},
          );
          putDated(
            'Show/2026-11-25 - Two.mp3',
            {'TDRC': '2026-11-26'},
          );

          final show = await scanShow('Show');

          expect(
            show.episodes.map((e) => (e.title, e.publishedAt)),
            [
              ('Two', DateTime(2026, 11, 26)),
              ('One', DateTime(2026, 11, 25)),
            ],
          );
        },
      );
    },
  );

  test(
    'computes MP3 durations from the frame headers',
    () async {
      // audio_metadata_reader reads this 8 s file as about 4.6 s.
      put(
        File('test/fixtures/durations/cbr32_info.mp3'),
        'Show/low.mp3',
      );

      final show = await scanShow('Show');

      expect(
        show.episodes.single.duration,
        const Duration(seconds: 8),
      );
    },
  );

  test(
    'prefers a cover image in the folder',
    () async {
      put(_tagged, 'Show/ep.mp3');
      put(_cover, 'Show/Cover.PNG');

      final show = await scanShow('Show');

      expect(
        show.podcast.artworkUrl,
        FakeFolderAccess.addressOf('$root/Show/Cover.PNG'),
      );
    },
  );

  test(
    'the cover is the first of the names, in the folder itself',
    () async {
      put(_tagged, 'Show/ep.mp3');
      put(_untagged, 'loose.mp3');
      folder.images['$root/Show/front.jpg'] = [1];
      folder.images['$root/Show/Cover.JPG'] = [2];
      folder.images['$root/Show/notes.jpg'] = [3];
      folder.images['$root/Show/Season 1/cover.jpg'] = [4];
      folder.images['$root/cover.jpg'] = [5];
      final cover = FakeFolderAccess.addressOf('$root/Show/Cover.JPG');

      final shows = valueOf(await scanner().scanAll(RootFolder(root)));
      expect(
        shows.map((s) => s.podcast.artworkUrl),
        [
          FakeFolderAccess.addressOf('$root/cover.jpg'),
          cover,
        ],
      );
      expect(
        (await scanShow('Show/')).podcast.artworkUrl,
        cover,
      );
    },
  );

  test(
    'a long scan gives what it has after each batch',
    () async {
      for (var i = 1; i <= 5; i++) {
        put(_untagged, 'Show/ep$i.mp3');
      }
      final old = await scanShow('Show');
      final known = KnownFiles(old.files.where((file) => file.episode.title != 'ep5'));
      for (var i = 1; i <= 4; i++) {
        File('$root/Show/ep$i.mp3').setLastModifiedSync(DateTime(2030));
      }
      folder.opened.clear();

      final parts = <List<String>>[];
      final [show] = valueOf(
        await scanner(batch: 2).scanAll(
          RootFolder(root),
          known: known,
          onPart: (part) async => parts.add([for (final episode in part.episodes) episode.title]),
        ),
      );

      expect(
        folder.opened.map((urls) => urls.length),
        [2, 2, 1],
      );
      expect(parts, hasLength(2));
      // A changed file is never missing: its rows would go.
      for (final part in parts) {
        expect(
          part,
          containsAll(['ep1', 'ep2', 'ep3', 'ep4']),
        );
      }
      expect(show.episodes, hasLength(5));
    },
  );

  test(
    'a gone file stays in the parts, until the end of the scan',
    () async {
      put(_untagged, 'Show/gone.mp3');
      final old = await scanShow('Show');
      File('$root/Show/gone.mp3').deleteSync();
      for (var i = 1; i <= 3; i++) {
        put(_untagged, 'Show/ep$i.mp3');
      }

      List<String> titles(ScannedShow show) {
        return [
          for (final episode in show.episodes) episode.title,
        ];
      }

      final parts = <List<String>>[];
      final [show] = valueOf(
        await scanner(batch: 2).scanAll(
          RootFolder(root),
          known: KnownFiles(old.files),
          onPart: (part) async => parts.add(titles(part)),
        ),
      );
      expect(parts.single, contains('gone'));
      expect(titles(show), isNot(contains('gone')));
    },
  );

  test(
    'a file that does not open: its name, then read again',
    () async {
      put(_tagged, 'Show/ep.mp3');
      folder.refuses = (path) => path.endsWith('ep.mp3');
      final closed = await scanShow('Show');
      expect(closed.episodes.single.title, 'ep');

      folder.refuses = (_) => false;
      final known = KnownFiles(closed.files);
      final read = await scanShow('Show', known: known);
      expect(read.filesRead, 1);
      expect(
        read.episodes.single.title,
        'Tagged episode',
      );

      // Known before, it keeps its tags.
      folder.refuses = (_) => true;
      File('$root/Show/ep.mp3').setLastModifiedSync(DateTime(2030));
      final kept = await scanShow('Show', known: KnownFiles(read.files));
      expect(
        kept.episodes.single.title,
        'Tagged episode',
      );
    },
  );

  test(
    'includes nested folders, skips hidden and non-audio files',
    () async {
      put(_untagged, 'Show/ep2.mp3');
      put(_untagged, 'Show/Season 1/ep1.mp3');
      put(_untagged, 'Show/.trashed-ep0.mp3');
      put(_untagged, 'Show/notes.txt');

      final show = await scanShow('Show');

      expect(
        show.episodes.map((e) => e.title),
        ['ep2', 'ep1'],
      );
    },
  );

  test(
    'sorts undated episodes by file name, last first',
    () async {
      for (final name in ['ep9', 'ep10', 'ep1', 'ep2']) {
        put(_untagged, 'Show/$name.mp3');
      }

      final show = await scanShow('Show');

      expect(
        show.episodes.map((e) => e.title),
        ['ep10', 'ep9', 'ep2', 'ep1'],
      );
    },
  );

  test(
    'reports a missing folder',
    () async {
      expect(
        failureOf(await scanner().scanAll(RootFolder('$root/nope'))),
        isA<FolderMissing>(),
      );
    },
  );

  test(
    'scans in a background isolate',
    () async {
      put(_untagged, 'Show/ep1.mp3');
      final shows = valueOf(await scanner().scanAll(RootFolder('$root/')));
      expect(shows.single.podcast.title, 'Show');

      final show = valueOf(
        await scanner().scanShow(
          RootFolder(root),
          ShowFolder('$root/Show'),
        ),
      );
      expect(show.episodes.single.title, 'ep1');
      final looseOnly = valueOf(await scanner().scanShow(RootFolder(root), ShowFolder(root)));
      expect(looseOnly.episodes, isEmpty);
    },
  );

  group(
    'incremental',
    () {
      test(
        'reuses unchanged files, reads new and changed ones',
        () async {
          put(_tagged, 'Show/tagged.mp3');
          put(_untagged, 'Show/plain.mp3');
          final first = await scanShow('Show');
          expect(first.filesRead, 2);
          final known = KnownFiles(first.files);

          final again = await scanShow('Show', known: known);
          expect(again.filesRead, 0);
          expect(again.episodes, first.episodes);
          // The author comes from the stored artists.
          expect(again.podcast.author, 'Jane Doe');

          put(_untagged, 'Show/new.mp3');
          File('$root/Show/plain.mp3').setLastModifiedSync(DateTime(2030));
          final changed = await scanShow('Show', known: known);
          expect(changed.filesRead, 2);
          expect(changed.files, hasLength(3));
        },
      );

      test(
        'a file read earlier but gone is not listed',
        () async {
          put(_untagged, 'Show/a.mp3');
          put(_untagged, 'Show/b.mp3');
          final first = await scanShow('Show');
          File('$root/Show/b.mp3').deleteSync();

          final again = await scanShow('Show', known: KnownFiles(first.files));

          expect(
            again.episodes.map((e) => e.title),
            ['a'],
          );
          expect(again.filesRead, 0);
        },
      );
    },
  );

  test(
    'a full scan deletes the covers no file uses',
    () async {
      put(_tagged, 'Show/tagged.mp3');
      final first = valueOf(await scanner().scanAll(RootFolder(root)));
      final oldCover = _coverOf(first.single.episodes.single);
      final old = DateTime.now().subtract(const Duration(hours: 1));
      oldCover.setLastModifiedSync(old);
      // An unused cover, and one written by a scan running at the same time.
      File('$cache/unused.jpg')
        ..writeAsBytesSync([1])
        ..setLastModifiedSync(old);
      File('$cache/just-written.jpg').writeAsBytesSync([2]);

      // The file changed: it gets a new cover.
      File('$root/Show/tagged.mp3').setLastModifiedSync(DateTime(2030));
      final again = valueOf(await scanner().scanAll(RootFolder(root)));

      final newCover = _coverOf(again.single.episodes.single);
      final left = Directory(cache).listSync().map((f) => f.path).toSet();
      expect(
        left,
        {newCover.path, '$cache/just-written.jpg'},
      );
      expect(oldCover.existsSync(), isFalse);
    },
  );

  test(
    'compareNatural orders numbers by value',
    () async {
      final names = ['ep10', 'Ep2', 'ep1', 'ep2b', 'intro'];
      expect(
        names..sort(compareNatural),
        [
          'ep1',
          'Ep2',
          'ep2b',
          'ep10',
          'intro',
        ],
      );
    },
  );
}

File _coverOf(Episode? episode) {
  return switch (episode?.imageUrl) {
    final url? => File.fromUri(url.value),
    null => fail('The episode has a cover'),
  };
}
