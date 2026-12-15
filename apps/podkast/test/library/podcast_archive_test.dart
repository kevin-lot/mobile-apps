import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/downloads.dart';
import 'package:podkast/src/library/podcast_archive.dart';
import 'package:podkast/src/library/polite_fetcher.dart';
import 'package:podkast/src/local/local_scanner.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';

import '../support/fake_folder.dart';
import '../support/fakes.dart';

final _podcast = Podcast(
  artworkUrl: Uri.parse('https://rf.net/art.png'),
  feedUrl: Uri.parse('https://rf.net/feed.xml'),
  title: 'Les pieds: sur terre',
);

/// Root ignores the file modes that the tests use to refuse a delete.
final bool _runsAsRoot = () {
  try {
    return (Process.runSync('id', ['--user']).stdout as String).trim() == '0';
  } on ProcessException {
    return false;
  }
}();

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory temp;
  late String root;
  late AppDatabase db;
  late DownloadManager downloads;
  late List<Uri> fetched;
  late FakeFolderAccess access;

  /// Serves each URL's path as its content; 404 for paths with "missing".
  http.Client server() => MockClient((request) async {
    fetched.add(request.url);
    if (request.url.path.contains('missing')) return http.Response('', 404);
    return http.Response(request.url.path, 200);
  });

  PodcastArchive archive({
    http.Client? client,
    List<Duration> retryDelays = const [],
  }) => PodcastArchive(
    coversDirectory: '${temp.path}/covers',
    downloads: downloads,
    folder: access,
    fetcher: PoliteFetcher(
      httpClient: client ?? server(),
      pause: Duration.zero,
      retryDelays: retryDelays,
    ),
    tempDirectory: '${temp.path}/tmp',
  );

  String folder() => '$root/Les pieds sur terre';
  List<String> names() =>
      (Directory(folder())
          .listSync()
          .map((f) => f.uri.pathSegments.last)
          .toList()
        ..sort());

  setUp(() async {
    temp = Directory.systemTemp.createTempSync('podkast_archive_');
    root = '${temp.path}/Podcasts';
    fetched = [];
    access = FakeFolderAccess();
    db = memoryDatabase();
    downloads = DownloadManager(
      db: db,
      directory: '${temp.path}/downloads',
      httpClient: server(),
    );
    await downloads.load();
  });

  tearDown(() async {
    await db.close();
    temp.deleteSync(recursive: true);
  });

  test('file names: date, safe title, the audio extension', () {
    expect(
      PodcastArchive.fileNameFor(
        _episode('1', date: DateTime(2026, 11, 5), title: ' What? / Why: '),
      ),
      '2026-11-05 - What Why.m4a',
    );
    expect(
      PodcastArchive.fileNameFor(
        Episode(
          audioUrl: Uri.parse('https://x.com/play?id=2'),
          guid: '2',
          mimeType: 'audio/mpeg',
          title: 'Trailer...',
        ),
      ),
      'Trailer.mp3',
    );
    expect(PodcastArchive.safeFileName('a' * 150), hasLength(100));
    // An emoji at the cut is left out, not cut in two.
    expect(PodcastArchive.safeFileName('${'a' * 99}😀b'), 'a' * 99);
  });

  test('a long name is cut to 255 bytes, with its date and extension', () {
    // 90 Japanese characters take 270 bytes.
    expect(PodcastArchive.safeFileName('話' * 90), '話' * 85);
    final name = PodcastArchive.fileNameFor(
      _episode('1', date: DateTime(2026, 11, 5), title: '話' * 90),
    );
    expect(name, '2026-11-05 - ${'話' * 79}.m4a');
    expect(utf8.encode(name).length, lessThanOrEqualTo(255));
  });

  test('a second long name with the same date still fits', () {
    final targets = PodcastArchive.targets(root, _podcast, [
      for (final id in ['1', '2'])
        _episode(id, date: DateTime(2026, 11, 5), title: '話' * 90),
    ]);
    final names = [for (final (_, path) in targets) path.split('/').last];
    expect(names.last, endsWith(' (2).m4a'));
    for (final name in names) {
      expect(utf8.encode(name).length, lessThanOrEqualTo(255));
    }
  });

  test('a name that fits keeps all its characters', () {
    final title = '話' * 79;
    expect(PodcastArchive.safeFileName(title), title);
  });

  test(
    'saves every episode and the cover into the podcast\'s folder',
    () async {
      final episodes = [
        _episode('2', date: DateTime(2026, 2, 1)),
        _episode('1', date: DateTime(2026, 1, 1)),
        // Same date and title: told apart.
        _episode('3', date: DateTime(2026, 1, 1), title: 'Episode 1'),
      ];

      final job = await archive().save(_podcast, episodes, root: root);

      expect((job.total, job.saved, job.failed), (3, 3, 0));
      expect(names(), [
        '2026-01-01 - Episode 1 (2).m4a',
        '2026-01-01 - Episode 1.m4a',
        '2026-02-01 - Episode 2.m4a',
        'cover.png',
      ]);
      expect(
        File('${folder()}/2026-02-01 - Episode 2.m4a').readAsStringSync(),
        '/2.m4a',
      );
      expect(Directory('${temp.path}/tmp').listSync(), isEmpty);
    },
  );

  test('a folder refusing images: the cover is kept in the app, and the '
      'scanner finds it there', () async {
    final covers = '${temp.path}/covers';
    access.refuses = (path) => path.endsWith('cover.png');

    await archive().save(_podcast, [_episode('1')], root: root);

    final kept = savedCoverFile(covers, folder());
    expect(kept.readAsStringSync(), '/art.png');
    final show = await LocalScanner(
      artworkCachePath: '${temp.path}/cache',
      folder: access,
      savedCoversPath: covers,
    ).scanShow(root, folder());
    expect(show.podcast.artworkUrl, Uri.file(kept.path));
  });

  test('saving again adds only the missing episodes', () async {
    final first = _episode('1', date: DateTime(2026, 1, 1));
    final second = _episode('2', date: DateTime(2026, 2, 1));
    await archive().save(_podcast, [first], root: root);
    fetched.clear();

    expect(await archive().missing(root, _podcast, [first, second]), [second]);
    final job = await archive().save(_podcast, [first, second], root: root);

    expect((job.total, job.saved), (1, 1));
    expect(fetched, [Uri.parse('https://cdn.rf.net/2.m4a?x=1')]);
  });

  test('an episode downloaded in the app is copied, not fetched', () async {
    final episode = _episode('1', date: DateTime(2026, 1, 1));
    await downloads.download(PodcastEpisode(_podcast, episode));
    fetched.clear();

    await archive().save(_podcast, [episode], root: root);

    expect(fetched, [_podcast.artworkUrl]);
    expect(names(), ['2026-01-01 - Episode 1.m4a', 'cover.png']);
  });

  test('an episode that the folder refuses is counted', () async {
    final episode = _episode('1', date: DateTime(2026, 1, 1));
    access.refuses = (path) => path.endsWith('.m4a');

    final job = await archive().save(_podcast, [episode], root: root);

    expect((job.saved, job.failed), (0, 1));
    expect(names(), ['cover.png']);
    expect(Directory('${temp.path}/tmp').listSync(), isEmpty);
  });

  test('without the access to the folder, every episode fails', () async {
    access.granted = false;
    final job = await archive().save(_podcast, [
      _episode('1'),
      _episode('2'),
    ], root: root);
    expect((job.saved, job.failed), (0, 2));
  });

  test('holds the download service while it saves', () async {
    final keepAlive = RecordingKeepAlive();
    downloads = DownloadManager(
      db: db,
      directory: '${temp.path}/downloads',
      httpClient: server(),
      keepAlive: keepAlive,
    );

    await archive().save(_podcast, [
      _episode('1', date: DateTime(2026, 1, 1)),
      _episode('2', date: DateTime(2026, 2, 1)),
    ], root: root);

    // The notification counts the episodes left.
    expect(keepAlive.calls, ['hold 2', 'hold 1', 'release']);
  });

  test('a save deletes the hidden copies that a killed save left', () async {
    final old = DateTime.now().subtract(const Duration(hours: 1));
    final left = File('${folder()}/.2026-01-01 - Episode 1.part.m4a')
      ..createSync(recursive: true)
      ..setLastModifiedSync(old);
    final cover = File('${temp.path}/covers/.abc.part.img')
      ..createSync(recursive: true)
      ..setLastModifiedSync(old);
    // A copy in progress, maybe of another save into this folder.
    final copying = File('${folder()}/.2026-03-01 - Other.part.m4a')
      ..createSync();
    final mine = File('${folder()}/.mine.m4a')
      ..createSync()
      ..setLastModifiedSync(old);

    await archive().save(_podcast, [
      _episode('2', date: DateTime(2026, 2, 1)),
    ], root: root);

    expect(left.existsSync(), isFalse);
    expect(cover.existsSync(), isFalse);
    expect(copying.existsSync(), isTrue);
    expect(mine.existsSync(), isTrue);
  });

  test(
    'a part file it cannot delete stays, and nothing fails',
    skip: _runsAsRoot ? 'root can delete a file in a read-only folder' : false,
    () async {
      final locked = Directory('${temp.path}/locked')..createSync();
      final part = File('${locked.path}/.x.part.mp3')
        ..createSync()
        ..setLastModifiedSync(
          DateTime.now().subtract(const Duration(hours: 1)),
        );
      Process.runSync('chmod', ['555', locked.path]);
      addTearDown(() => Process.runSync('chmod', ['755', locked.path]));

      await PodcastArchive.deleteParts(locked);

      expect(part.existsSync(), isTrue);
    },
  );

  test(
    'a failed episode is counted, leaves no file, and the rest go on',
    () async {
      final job = await archive().save(_podcast, [
        _episode(
          '1',
          date: DateTime(2026, 1, 1),
          url: 'https://x.com/missing.mp3',
        ),
        _episode('2', date: DateTime(2026, 2, 1)),
      ], root: root);

      expect((job.saved, job.failed), (1, 1));
      expect(names(), ['2026-02-01 - Episode 2.m4a', 'cover.png']);
    },
  );

  test('cancel stops after the episode being saved', () async {
    final saving = archive();
    final episodes = [
      for (var i = 1; i <= 3; i++) _episode('$i', date: DateTime(2026, i)),
    ];
    var cancelled = false;
    saving.addListener(() {
      if (!cancelled && (saving.jobFor(_podcast)?.saved ?? 0) == 1) {
        cancelled = true;
        saving.cancel(_podcast);
      }
    });

    final job = await saving.save(_podcast, episodes, root: root);

    expect((job.cancelled, job.saved), (true, 1));
    expect(saving.jobFor(_podcast), isNull);
  });

  test('cancel tells the listeners at once, and only once', () async {
    final saving = archive();
    var told = 0;
    var tapped = false;
    saving.addListener(() {
      if (tapped || (saving.jobFor(_podcast)?.saved ?? 0) != 1) return;
      tapped = true;
      final before = told;
      saving.cancel(_podcast);
      expect(told, before + 1);
      // A second tap changes nothing.
      saving.cancel(_podcast);
      expect(told, before + 1);
    });
    saving.addListener(() => told++);

    final job = await saving.save(_podcast, [
      for (var i = 1; i <= 3; i++) _episode('$i', date: DateTime(2026, i)),
    ], root: root);
    expect(job.cancelled, isTrue);
  });

  group('busy servers', () {
    /// 429 for [busyHost] the first [refusals] times, with [retryAfter].
    http.Client limiting({
      String busyHost = 'cdn.rf.net',
      int refusals = 1 << 30,
      String? retryAfter,
    }) {
      var refused = 0;
      return MockClient((request) async {
        fetched.add(request.url);
        if (request.url.host == busyHost && refused < refusals) {
          refused++;
          return http.Response('', 429, headers: {'retry-after': ?retryAfter});
        }
        return http.Response(request.url.path, 200);
      });
    }

    final episodes = [
      _episode('1', date: DateTime(2026, 1, 1)),
      _episode('2', date: DateTime(2026, 2, 1)),
      _episode('3', date: DateTime(2026, 3, 1), url: 'https://other.net/3.mp3'),
    ];

    test('a refused episode is tried again, from the feed\'s URL', () async {
      final job = await archive(
        client: limiting(refusals: 1),
        retryDelays: [Duration.zero],
      ).save(_podcast, episodes.take(1).toList(), root: root);

      expect((job.saved, job.failed), (1, 0));
      final tries = fetched.where((u) => u.path == '/1.m4a').toList();
      expect(tries, [episodes[0].audioUrl, episodes[0].audioUrl]);
    });

    test('a server still refusing is left for this save; other servers go '
        'on', () async {
      final job = await archive(
        client: limiting(),
        retryDelays: [Duration.zero],
      ).save(_podcast, episodes, root: root);

      expect((job.saved, job.failed, job.limited), (1, 2, 2));
      // Episode 2 isn't asked for: its server refused episode 1 twice.
      expect(fetched.where((u) => u.path == '/2.m4a'), isEmpty);
      expect(names(), ['2026-03-01 - Episode 3.mp3', 'cover.png']);
    });

    test('a Retry-After beyond the longest wait: given up at once', () async {
      final job = await archive(
        client: limiting(retryAfter: '3600'),
        retryDelays: [Duration.zero, Duration.zero],
      ).save(_podcast, episodes, root: root);

      expect((job.saved, job.limited), (1, 2));
      expect(fetched.where((u) => u.path == '/1.m4a'), hasLength(1));
    });

    test('cancel ends a wait at once', () async {
      final saving = archive(
        client: limiting(),
        retryDelays: [const Duration(minutes: 1)],
      );
      saving.addListener(() {
        if (saving.jobFor(_podcast)?.waitingUntil != null) {
          saving.cancel(_podcast);
        }
      });

      final job = await saving
          .save(_podcast, episodes, root: root)
          .timeout(const Duration(seconds: 5));

      expect((job.cancelled, job.saved, job.failed), (true, 0, 0));
    });
  });
}

Episode _episode(String id, {DateTime? date, String? title, String? url}) =>
    Episode(
      audioUrl: Uri.parse(url ?? 'https://cdn.rf.net/$id.m4a?x=1'),
      guid: id,
      publishedAt: date,
      title: title ?? 'Episode $id',
    );
