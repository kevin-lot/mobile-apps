import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/download_keep_alive.dart';
import 'package:podkast/src/library/downloads.dart';
import 'package:podkast/src/library/subscriptions.dart';
import 'package:podkast/src/local/folder_failure.dart';
import 'package:podkast/src/local/local_library.dart';
import 'package:podkast/src/local/local_scanner.dart';
import 'package:podkast/src/local/podcast_folders.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';

import '../support/fake_folder.dart';
import '../support/fake_local.dart';
import '../support/fake_storage.dart';

final _bytes = List.generate(3000, (i) => i % 256);

final _episode = Episode(
  audioUrl: AudioUrl(
    Uri.parse(
      'https://cdn.example.com/audio/ep1.MP3?token=x',
    ),
  ),
  guid: EpisodeId('ep-1'),
  title: 'Episode 1',
);

final _item = PodcastEpisode(_show, _episode);

final _show = Podcast(
  artworkUrl: ArtworkUrl(Uri.parse('https://example.com/art.png')),
  feedUrl: FeedUrl(
    Uri.parse(
      'https://example.com/feed.xml',
    ),
  ),
  title: 'Show',
);

final class _SlowExists extends IOOverrides {
  @override
  File createFile(String path) {
    return _SlowExistsFile(super.createFile(path));
  }
}

/// Waits for [copied] before it copies an episode, after it tells [copying].
class _GatedFolderAccess extends FakeFolderAccess {
  _GatedFolderAccess(
    this.copying,
    this.copied,
  );

  final Future<void> copied;
  final Completer<void> copying;

  @override
  Future<Result<void, FolderFailure>> save(
    File source,
    FilePath path, {
    required FileName part,
    required RootFolder root,
  }) async {
    if (path.value.endsWith('.mp3')) {
      if (!copying.isCompleted) copying.complete();
      await copied;
    }
    return super.save(source, path, part: part, root: root);
  }
}

/// A scanner whose full scan waits for [gate] after it listed the folder.
class _GatedScanner extends LocalScanner {
  _GatedScanner({
    required super.artworkCache,
    required super.folder,
  });

  Future<void>? gate;

  @override
  Future<Result<List<ScannedShow>, FolderFailure>> scanAll(
    RootFolder root, {
    KnownFiles known = const KnownFiles.none(),
    Future<void> Function(Map<FolderUrl, FeedUrl> links)? onLinks,
    Future<void> Function(ScannedShow show)? onPart,
  }) async {
    final shows = await super.scanAll(
      root,
      known: known,
      onLinks: onLinks,
      onPart: onPart,
    );
    await gate;
    return shows;
  }
}

/// A file whose [exists] answers late: another delete can come before its use.
class _SlowExistsFile implements File {
  _SlowExistsFile(this._file);

  final File _file;

  @override
  Directory get parent {
    return _file.parent;
  }

  @override
  String get path {
    return _file.path;
  }

  @override
  Future<FileSystemEntity> delete({bool recursive = false}) {
    return _file.delete(recursive: recursive);
  }

  @override
  Future<bool> exists() async {
    final found = await _file.exists();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return found;
  }

  @override
  bool existsSync() {
    return _file.existsSync();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return super.noSuchMethod(invocation);
  }

  @override
  IOSink openWrite({
    Encoding encoding = utf8,
    FileMode mode = FileMode.write,
  }) {
    return _file.openWrite(encoding: encoding, mode: mode);
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late Directory dir;
  late String root;
  late FakeFolderAccess access;
  late LocalLibrary library;
  late List<Uri> fetched;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('podkast_dl_');
    root = '${dir.path}/Podcasts';
    Directory(root).createSync();
    access = FakeFolderAccess();
    fetched = [];
    library = fakeLibrary(
      db: db,
      folder: MemoryFolderPreference(RootFolder(root)),
      folderAccess: access,
      scanner: LocalScanner(
        artworkCache: Directory('${dir.path}/art'),
        folder: access,
      ),
    );
    await library.init();
  });
  tearDown(() async {
    library.dispose();
    await db.close();
    dir.deleteSync(recursive: true);
  });

  /// Serves [_bytes] for audio, and a small image for the cover.
  http.Client server({
    Completer<void>? gate,
    int status = 200,
  }) {
    return MockClient.streaming((request, _) async {
      fetched.add(request.url);
      expect(
        request.headers['User-Agent'],
        startsWith('Podkast/'),
      );
      if (request.url.path.endsWith('.png')) {
        return http.StreamedResponse(Stream.value([1, 2, 3]), 200);
      }
      Stream<List<int>> body() async* {
        yield _bytes.sublist(0, 1000);
        if (gate != null) await gate.future;
        yield _bytes.sublist(1000);
      }

      return http.StreamedResponse(
        status == 200 ? body() : const Stream.empty(),
        status,
        contentLength: status == 200 ? _bytes.length : 0,
      );
    });
  }

  DownloadManager manager(
    http.Client client, {
    DownloadKeepAlive? keepAlive,
  }) {
    final downloads = DownloadManager(
      db: db,
      folders: PodcastFolders(
        coversDirectory: Directory('${dir.path}/covers'),
        folder: access,
        httpClient: client,
        library: library,
        tempDirectory: Directory('${dir.path}/temp'),
      ),
      httpClient: client,
      keepAlive: keepAlive,
      library: library,
      tempDirectory: Directory('${dir.path}/temp'),
    );
    addTearDown(downloads.dispose);
    return downloads;
  }

  /// Subscribes to [_show]: only then its files can go.
  Future<void> subscribe() async {
    final subscriptions = SubscriptionStore(db);
    addTearDown(subscriptions.dispose);
    await subscriptions.subscribe(_show);
  }

  Future<void> unsubscribe() async {
    final subscriptions = SubscriptionStore(db);
    addTearDown(subscriptions.dispose);
    await subscriptions.load();
    await subscriptions.unsubscribe(_show.feedUrl);
  }

  List<String> filesIn(String folder) {
    return [
      if (Directory(folder).existsSync())
        for (final entity in Directory(folder).listSync()) entity.path.split('/').last,
    ]..sort();
  }

  test(
    'transfers 3 at a time, the others wait their turn',
    () async {
      final gate = Completer<void>();
      var requests = 0;
      final client = MockClient.streaming((request, _) async {
        if (!request.url.path.endsWith('.png')) requests++;
        Stream<List<int>> body() async* {
          await gate.future;
          yield _bytes;
        }

        return http.StreamedResponse(
          body(),
          200,
          contentLength: _bytes.length,
        );
      });
      await subscribe();
      final downloads = manager(client);
      await downloads.load();
      final episodes = [for (var i = 0; i < 4; i++) _numbered(i)];

      final all = Future.wait([
        for (final e in episodes) downloads.download(PodcastEpisode(_show, e)),
      ]);
      await pumpEventQueue();
      expect(requests, DownloadManager.maxConcurrent);
      // Waiting ones show as downloading.
      expect(
        downloads.all.map((d) => d.status).toSet(),
        {
          DownloadStatus.downloading,
        },
      );

      gate.complete();
      await all;
      expect(requests, 4);
      expect(downloads.all, hasLength(4));
      expect(
        downloads.all.every((d) => d.isDone),
        isTrue,
      );
    },
  );

  test(
    'holds the download service while downloads run or wait, '
    'then releases it',
    () async {
      final gate = Completer<void>();
      final keepAlive = RecordingKeepAlive();
      final downloads = manager(server(gate: gate), keepAlive: keepAlive);

      final first = downloads.download(_item);
      final other = downloads.download(PodcastEpisode(_show, _numbered(2)));
      await pumpEventQueue();
      expect(keepAlive.calls, ['hold 1', 'hold 2']);

      gate.complete();
      await Future.wait([first, other]);
      expect(
        keepAlive.calls.sublist(2),
        ['hold 1', 'release'],
      );
    },
  );

  test(
    'a download goes into the folder of its podcast, with its link and '
    'its cover; no row stays',
    () async {
      await subscribe();
      final downloads = manager(server());
      await downloads.load();
      expect(downloads.localFileFor(_item), isNull);

      await downloads.download(_item);

      expect(
        filesIn('$root/Show'),
        [
          '.podkast.json',
          'Episode 1.mp3',
          'cover.png',
        ],
      );
      expect(
        File('$root/Show/Episode 1.mp3').readAsBytesSync(),
        _bytes,
      );
      expect(
        jsonDecode(File('$root/Show/.podkast.json').readAsStringSync()),
        {
          'feedUrl': 'https://example.com/feed.xml',
          'title': 'Show',
        },
      );
      expect(
        await db.select(db.downloads).get(),
        isEmpty,
      );
      // The cache of the app keeps nothing.
      expect(filesIn('${dir.path}/temp'), isEmpty);

      final info = downloads.infoFor(_item);
      expect(info?.isDone, isTrue);
      expect(info?.progress, 1);
      expect(
        downloads.localFileFor(_item),
        Uri.file('$root/Show/Episode 1.mp3'),
      );
      expect(
        downloads.all.single.filePath,
        '$root/Show/Episode 1.mp3',
      );
      expect(
        downloads.totalBytesOnDisk,
        _bytes.length,
      );
      // The podcast and its folder: one podcast.
      expect(
        library.folderOf(_show.feedUrl),
        Uri.directory('$root/Show'),
      );
    },
  );

  test(
    'a second download goes into the same folder; a third does nothing '
    'when the file is there',
    () async {
      final downloads = manager(server());
      await Future.wait([
        downloads.download(_item),
        downloads.download(PodcastEpisode(_show, _numbered(2))),
      ]);
      fetched.clear();
      await downloads.download(_item);

      expect(fetched, isEmpty);
      expect(
        Directory(root).listSync().map((e) => e.path),
        ['$root/Show'],
      );
      expect(
        filesIn('$root/Show'),
        contains('Episode 2.mp3'),
      );
    },
  );

  test(
    'a folder with the title and no link to the feed stays as it is: the '
    'download goes to "(2)"',
    () async {
      Directory('$root/Show').createSync();
      File('$root/Show/mine.mp3').writeAsBytesSync([1]);
      final downloads = manager(server());

      await downloads.download(_item);

      expect(filesIn('$root/Show'), ['mine.mp3']);
      expect(
        filesIn('$root/Show (2)'),
        contains('Episode 1.mp3'),
      );
    },
  );

  test(
    'a renamed folder keeps its link: the next download goes there',
    () async {
      final downloads = manager(server());
      await downloads.download(_item);
      Directory('$root/Show').renameSync('$root/Mine');
      await library.rescan();

      await downloads.download(PodcastEpisode(_show, _numbered(2)));

      expect(
        Directory('$root/Show').existsSync(),
        isFalse,
      );
      expect(
        filesIn('$root/Mine'),
        contains('Episode 2.mp3'),
      );
      expect(downloads.infoFor(_item)?.isDone, isTrue);
    },
  );

  test(
    'two folders with one feed: the first by path is the linked one',
    () async {
      final link = jsonEncode({'feedUrl': '${_show.feedUrl}', 'title': 'Show'});
      for (final name in ['B', 'A']) {
        Directory('$root/$name').createSync();
        File('$root/$name/.podkast.json').writeAsStringSync(link);
        File('$root/$name/x.mp3').writeAsBytesSync([1]);
      }
      await library.rescan();

      expect(
        library.folderOf(_show.feedUrl),
        Uri.directory('$root/A'),
      );
      expect(
        library.feedOf(FolderUrl(Uri.directory('$root/A'))),
        _show.feedUrl,
      );
      expect(
        library.feedOf(FolderUrl(Uri.directory('$root/B'))),
        isNull,
      );
    },
  );

  test(
    'a link that does not read is no link',
    () async {
      Directory('$root/Show').createSync();
      File('$root/Show/.podkast.json').writeAsStringSync('{not json');
      File('$root/Show/x.mp3').writeAsBytesSync([1]);
      await library.rescan();

      expect(library.linkedFolders, isEmpty);
    },
  );

  test(
    'a file of the same name is replaced',
    () async {
      Directory('$root/Show').createSync();
      File('$root/Show/.podkast.json').writeAsStringSync(
        jsonEncode(
          {'feedUrl': '${_show.feedUrl}'},
        ),
      );
      File('$root/Show/Episode 1.mp3').writeAsBytesSync([9]);
      final downloads = manager(server());

      await downloads.download(_item);

      expect(
        File('$root/Show/Episode 1.mp3').readAsBytesSync(),
        _bytes,
      );
    },
  );

  test(
    'the old hidden copies of a killed download go',
    () async {
      Directory('$root/Show').createSync();
      File('$root/Show/.podkast.json').writeAsStringSync(
        jsonEncode(
          {'feedUrl': '${_show.feedUrl}'},
        ),
      );
      final old = File('$root/Show/.0123456789abcdef.part.mp3')
        ..writeAsBytesSync([1])
        ..setLastModifiedSync(DateTime.now().subtract(const Duration(hours: 1)));
      final recent = File('$root/Show/.fedcba9876543210.part.mp3')..writeAsBytesSync([1]);
      final downloads = manager(server());

      await downloads.download(_item);

      expect(old.existsSync(), isFalse);
      // Another download may still write it.
      expect(recent.existsSync(), isTrue);
    },
  );

  test(
    'marks HTTP errors as failed and allows a retry',
    () async {
      final failing = manager(server(status: 404));
      await failing.download(_item);
      expect(
        failing.infoFor(_item)?.status,
        DownloadStatus.failed,
      );
      expect(filesIn(root), isEmpty);
      expect(filesIn('${dir.path}/temp'), isEmpty);
      expect(
        failing.all.single.status,
        DownloadStatus.failed,
      );

      final downloads = manager(server());
      await downloads.load();
      expect(
        downloads.infoFor(_item)?.status,
        DownloadStatus.failed,
      );
      await downloads.download(_item);
      expect(downloads.infoFor(_item)?.isDone, isTrue);
    },
  );

  test(
    'without a folder, a download fails',
    () async {
      await library.stopUsingFolder();
      final downloads = manager(server());

      await downloads.download(_item);

      expect(
        downloads.infoFor(_item)?.status,
        DownloadStatus.failed,
      );
    },
  );

  test(
    'a server that sends more than it said: failed, no file',
    () async {
      final liar = MockClient.streaming(
        (request, _) async => http.StreamedResponse(
          Stream.value(_bytes),
          200,
          contentLength: 10,
        ),
      );
      final downloads = manager(liar);
      await downloads.download(_item);

      expect(
        downloads.infoFor(_item)?.status,
        DownloadStatus.failed,
      );
      expect(filesIn(root), isEmpty);
    },
  );

  test(
    'a running download tells its bytes and the size',
    () async {
      final gate = Completer<void>();
      final downloads = manager(server(gate: gate));
      final progress = Completer<DownloadInfo>();
      downloads.addListener(() {
        final info = downloads.infoFor(_item);
        if (info == null || info.receivedBytes == ByteSize.zero) return;
        if (!progress.isCompleted) progress.complete(info);
      });

      final running = downloads.download(_item);
      final info = await progress.future.timeout(const Duration(seconds: 5));
      expect(info.isDownloading, isTrue);
      expect(info.receivedBytes, ByteSize(1000));
      expect(info.totalBytes, ByteSize(_bytes.length));

      gate.complete();
      await running;
    },
  );

  test(
    'cancel stops the transfer and removes everything',
    () async {
      final gate = Completer<void>();
      final downloads = manager(server(gate: gate));

      final running = downloads.download(_item);
      await pumpEventQueue();
      expect(
        downloads.infoFor(_item)?.isDownloading,
        isTrue,
      );

      await downloads.cancel(_item);
      gate.complete();
      await running;

      expect(downloads.infoFor(_item), isNull);
      expect(filesIn(root), isEmpty);
      expect(filesIn('${dir.path}/temp'), isEmpty);
      expect(
        await db.select(db.downloads).get(),
        isEmpty,
      );
    },
  );

  test(
    'cancel while a download waits, then download again: only the new one '
    'counts, and a cancel stops it',
    () async {
      final gate = Completer<void>();
      final mine = Completer<void>();
      final client = MockClient.streaming((request, _) async {
        final wait = request.url == _episode.audioUrl ? mine : gate;
        Stream<List<int>> body() async* {
          yield [1];
          await wait.future;
          yield [2];
        }

        return http.StreamedResponse(
          request.url.path.endsWith('.png') ? Stream.value([1]) : body(),
          200,
        );
      });
      final keepAlive = RecordingKeepAlive();
      final downloads = manager(client, keepAlive: keepAlive);
      final others = [
        for (var i = 0; i < DownloadManager.maxConcurrent; i++) downloads.download(PodcastEpisode(_show, _numbered(i))),
      ];
      final cancelled = downloads.download(_item);
      await pumpEventQueue();
      await downloads.cancel(_item);
      final again = downloads.download(_item);
      await pumpEventQueue();

      gate.complete();
      await Future.wait([...others, cancelled]);
      expect(
        downloads.infoFor(_item)?.isDownloading,
        isTrue,
      );
      expect(keepAlive.calls.last, 'hold 1');

      await downloads.cancel(_item);
      expect(keepAlive.calls.last, 'release');
      mine.complete();
      await again;
      expect(downloads.infoFor(_item), isNull);
      expect(
        filesIn('$root/Show'),
        isNot(contains('Episode 1.mp3')),
      );
      expect(filesIn('${dir.path}/temp'), isEmpty);
    },
  );

  for (final (silence, answers) in [
    ('before its answer', false),
    ('in the middle of the file', true),
  ]) {
    test(
      'a cancel frees the slot of a server silent $silence',
      () async {
        final asked = StreamController<void>();
        final silent = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => silent.close(force: true));
        silent.listen((request) async {
          if (answers) {
            request.response
              ..contentLength = 2000
              ..bufferOutput = false
              ..add([1, 2, 3]);
          }
          asked.add(null);
        });
        final downloads = manager(newHttpClient());
        PodcastEpisode of(int i) {
          return PodcastEpisode(
            _show,
            Episode(
              audioUrl: AudioUrl(
                Uri.parse(
                  'http://127.0.0.1:${silent.port}/$i.mp3',
                ),
              ),
              guid: EpisodeId('silent-$i'),
              title: 'Silent $i',
            ),
          );
        }

        final running = [
          for (var i = 0; i < DownloadManager.maxConcurrent; i++) downloads.download(of(i)),
        ];
        await asked.stream.take(DownloadManager.maxConcurrent).drain<void>();

        await downloads.cancel(of(0));
        // Well before the 30 s of the client.
        await running.first.timeout(const Duration(seconds: 5));
        expect(downloads.infoFor(of(0)), isNull);

        for (var i = 1; i < DownloadManager.maxConcurrent; i++) {
          await downloads.cancel(of(i));
        }
        await Future.wait(running);
        expect(filesIn('${dir.path}/temp'), isEmpty);
      },
    );
  }

  test(
    'a cancel frees the slot of a server that does not connect',
    () async {
      final never = Completer<http.StreamedResponse>();
      final downloads = manager(
        MockClient.streaming(
          (_, _) => never.future,
        ),
      );

      final running = downloads.download(_item);
      await pumpEventQueue();
      await downloads.cancel(_item);

      await running.timeout(const Duration(seconds: 5));
      expect(downloads.infoFor(_item), isNull);
    },
  );

  test(
    'a cancel just after the start stops the download',
    () async {
      final downloads = manager(server());

      final running = downloads.download(_item);
      await downloads.cancel(_item);
      await running;

      expect(fetched, isEmpty);
      expect(downloads.all, isEmpty);
      expect(
        await db.select(db.downloads).get(),
        isEmpty,
      );
    },
  );

  test(
    'a cancel and the end of its transfer delete the same part file: no '
    'error',
    () async {
      final gate = Completer<void>();
      await IOOverrides.runWithIOOverrides(
        () async {
          final downloads = manager(server(gate: gate));
          final running = downloads.download(_item);
          final part = downloads.infoFor(_item)?.filePath ?? fail('The download has begun');
          while (!File(part.value).existsSync()) {
            await Future<void>.delayed(const Duration(milliseconds: 1));
          }

          final cancelled = downloads.cancel(_item);
          gate.complete();
          await Future.wait([running, cancelled]);

          expect(File(part.value).existsSync(), isFalse);
        },
        _SlowExists(),
      );
    },
  );

  test(
    'a first scan that fails still starts the cut downloads',
    () async {
      await db
          .into(db.podcasts)
          .insertOnConflictUpdate(
            PodcastsCompanion.insert(
              feedUrl: '${_show.feedUrl}',
              title: _show.title,
            ),
          );
      final cut = manager(server(gate: Completer<void>()));
      unawaited(cut.download(_item));
      await pumpEventQueue();
      final downloads = manager(server());
      await downloads.load();
      expect(
        downloads.infoFor(_item)?.isDownloading,
        isTrue,
      );

      await expectLater(
        downloads.resumeAfter(Future.error(StateError('a bug'))),
        throwsStateError,
      );

      expect(downloads.infoFor(_item)?.isDone, isTrue);
    },
  );

  test(
    'a cover that is a web page, or too large, is not saved',
    () async {
      await subscribe();
      final megabyte = List.filled(1024 * 1024, 7);
      for (final (body, type) in [
        (Stream.value(utf8.encode('<html>')), 'text/html; charset=utf-8'),
        (Stream.fromIterable(List.filled(21, megabyte)), 'image/png'),
      ]) {
        final audio = server();
        final downloads = manager(
          MockClient.streaming(
            (request, bodyStream) async => request.url.path.endsWith('.png')
                ? http.StreamedResponse(
                    body,
                    200,
                    headers: {'content-type': type},
                  )
                : audio.send(http.Request('GET', request.url)..headers.addAll(request.headers)),
          ),
        );
        await downloads.download(_item);

        expect(
          filesIn('$root/Show'),
          ['.podkast.json', 'Episode 1.mp3'],
        );
        await downloads.deleteAll([_item]);
      }
    },
  );

  test(
    'delete removes the file in the folder',
    () async {
      await subscribe();
      final downloads = manager(server());
      await downloads.download(_item);

      await downloads.deleteAll([_item]);

      expect(downloads.infoFor(_item), isNull);
      expect(downloads.localFileFor(_item), isNull);
      expect(
        filesIn('$root/Show'),
        ['.podkast.json', 'cover.png'],
      );
      expect(downloads.all, isEmpty);
    },
  );

  test(
    'a file that the user put in the folder stays',
    () async {
      await subscribe();
      final downloads = manager(server());
      await downloads.download(_item);
      Directory('$root/Mine').createSync();
      File('$root/Mine/a.mp3').writeAsBytesSync([1]);
      // Beside the download, and with its name in a folder of the user.
      File('$root/Show/mine.mp3').writeAsBytesSync([1]);
      Directory('$root/Show/Own').createSync();
      File('$root/Show/Own/Episode 1.mp3').writeAsBytesSync([1]);
      await library.rescan();
      await downloads.load();
      await pumpEventQueue();
      expect(
        [for (final info in downloads.all) info.filePath.value],
        ['$root/Show/Episode 1.mp3'],
      );
      expect(
        downloads.totalBytesOnDisk,
        _bytes.length,
      );

      await downloads.deleteAll([for (final file in library.files) file.item]);

      expect(filesIn('$root/Mine'), ['a.mp3']);
      expect(
        filesIn('$root/Show'),
        [
          '.podkast.json',
          'Own',
          'cover.png',
          'mine.mp3',
        ],
      );
      expect(
        filesIn('$root/Show/Own'),
        ['Episode 1.mp3'],
      );
    },
  );

  test(
    'a download stays after unsubscribing; it can go after a new '
    'subscription',
    () async {
      await subscribe();
      final downloads = manager(server());
      await downloads.load();
      await downloads.download(_item);
      await pumpEventQueue();
      expect(
        downloads.infoFor(_item)?.isProtected,
        isFalse,
      );

      await unsubscribe();
      // Before the page knows: the answer comes from the database.
      await downloads.deleteAll([_item]);
      expect(
        filesIn('$root/Show'),
        contains('Episode 1.mp3'),
      );
      await pumpEventQueue();
      expect(
        downloads.infoFor(_item)?.isProtected,
        isTrue,
      );

      await subscribe();
      await pumpEventQueue();
      expect(
        downloads.infoFor(_item)?.isProtected,
        isFalse,
      );
      await downloads.deleteAll([_item]);
      expect(
        filesIn('$root/Show'),
        isNot(contains('Episode 1.mp3')),
      );
    },
  );

  Future<List<String>> downloadedPaths() async {
    return [
      for (final row in await db.select(db.downloadedFiles).get()) row.path,
    ];
  }

  test(
    'a download goes, also when the feed changed its title or has it no '
    'more',
    () async {
      await subscribe();
      for (final change in [
        const EpisodesCompanion(title: Value('New title')),
        EpisodesCompanion(removedAt: Value(DateTime(2026))),
      ]) {
        final downloads = manager(server());
        await downloads.load();
        await downloads.download(_item);
        await db.update(db.episodes).write(change);
        await pumpEventQueue();
        final file = downloads.all.single;
        expect(
          file.filePath,
          '$root/Show/Episode 1.mp3',
        );

        expect(
          await downloads.deleteAll([file.item]),
          0,
        );

        expect(
          filesIn('$root/Show'),
          isNot(contains('Episode 1.mp3')),
        );
        expect(await downloadedPaths(), isEmpty);
      }
    },
  );

  test(
    'a file with the name of an episode can go, with no download',
    () async {
      await subscribe();
      final downloads = manager(server());
      await downloads.load();
      await downloads.download(_item);
      // As after a new install.
      await db.delete(db.downloadedFiles).go();
      await pumpEventQueue();

      expect(downloads.all, hasLength(1));
      expect(
        downloads.infoFor(_item)?.isProtected,
        isFalse,
      );
    },
  );

  test(
    'a file deleted out of the app is no download any more',
    () async {
      await subscribe();
      final downloads = manager(server());
      await downloads.load();
      await downloads.download(_item);
      expect(
        await downloadedPaths(),
        ['$root/Show/Episode 1.mp3'],
      );

      // Also when the user unsubscribed.
      await unsubscribe();
      File('$root/Show/Episode 1.mp3').deleteSync();
      await library.rescan();
      expect(await downloadedPaths(), isEmpty);

      // A new file there, which is no episode of the feed, is the user's.
      await db
          .update(db.episodes)
          .write(
            const EpisodesCompanion(
              title: Value('New title'),
            ),
          );
      File('$root/Show/Episode 1.mp3').writeAsBytesSync([1]);
      await library.rescan();
      await subscribe();
      await pumpEventQueue();
      expect(downloads.all, isEmpty);
    },
  );

  test(
    'a scan of a show keeps the downloads of the other shows',
    () async {
      await subscribe();
      final downloads = manager(server());
      await downloads.download(_item);
      Directory('$root/Mine').createSync();
      File('$root/Mine/a.mp3').writeAsBytesSync([1]);

      valueOf(await library.scanChanged([RootFolder(root).show(FileName('Mine'))]));

      expect(
        await downloadedPaths(),
        ['$root/Show/Episode 1.mp3'],
      );
    },
  );

  test(
    'a file set aside is out of the lists until it is put back',
    () async {
      await subscribe();
      final downloads = manager(server());
      await downloads.load();
      await downloads.download(_item);

      expect(downloads.setAside([_item]), isEmpty);
      final files = downloads.aside;
      expect(files, hasLength(1));
      expect(downloads.all, isEmpty);
      expect(downloads.totalBytesOnDisk, 0);
      expect(downloads.infoFor(_item), isNull);
      // The question of an unsubscribe counts it.
      expect(
        downloads.filesOf(_show.feedUrl),
        hasLength(1),
      );

      downloads.putBack(files);
      expect(downloads.aside, isEmpty);
      expect(downloads.infoFor(_item)?.isDone, isTrue);
      // Too late: nothing goes.
      expect(
        await downloads.deleteAside(files),
        0,
      );
      expect(
        filesIn('$root/Show'),
        contains('Episode 1.mp3'),
      );

      // A new download asks for the file again: no transfer, and it stays.
      downloads.setAside([_item]);
      fetched.clear();
      await downloads.download(_item);
      expect(fetched, isEmpty);
      expect(downloads.infoFor(_item)?.isDone, isTrue);
    },
  );

  test(
    'a file that Android does not delete is counted, and comes '
    'back',
    () async {
      await subscribe();
      final downloads = manager(server());
      await downloads.load();
      await downloads.download(_item);
      access.refuses = (path) => path.endsWith('.mp3');

      expect(await downloads.deleteAll([_item]), 1);
      downloads.setAside([_item]);
      final deleting = downloads.deleteAside(downloads.aside);
      // Out of the lists until the end, and too late for an undo.
      expect(downloads.all, isEmpty);
      expect(downloads.aside, isEmpty);
      expect(await deleting, 1);

      expect(downloads.all, hasLength(1));
      expect(
        await downloadedPaths(),
        ['$root/Show/Episode 1.mp3'],
      );
    },
  );

  test(
    'cancelAllFor stops the downloads of a podcast; its files stay',
    () async {
      final gate = Completer<void>();
      final downloads = manager(server());
      await downloads.download(_item);
      final slow = manager(server(gate: gate));
      final running = slow.download(PodcastEpisode(_show, _numbered(2)));
      await pumpEventQueue();

      await slow.cancelAllFor(_show.feedUrl);
      gate.complete();
      await running;

      expect(
        filesIn('$root/Show'),
        contains('Episode 1.mp3'),
      );
      expect(
        filesIn('$root/Show'),
        isNot(contains('Episode 2.mp3')),
      );
      expect(
        await db.select(db.downloads).get(),
        isEmpty,
      );
    },
  );

  test(
    'the files of the folder that are no episode of the feed',
    () async {
      final downloads = manager(server());
      await downloads.download(_item);
      File('$root/Show/renamed.mp3').writeAsBytesSync([1]);
      await library.rescan();

      expect(
        [
          for (final file in library.otherFiles(_show.feedUrl, [_episode])) file.title,
        ],
        ['renamed'],
      );
    },
  );

  test(
    'on load, a download that the end of the app cut starts again from '
    'zero after the scan',
    () async {
      final gate = Completer<void>();
      final killed = manager(server(gate: gate));
      // It never ends: as an app that Android killed.
      unawaited(killed.download(_item));
      await pumpEventQueue();

      final downloads = manager(server());
      await downloads.load();
      expect(
        downloads.infoFor(_item)?.isDownloading,
        isTrue,
      );
      expect(
        downloads.infoFor(_item)?.receivedBytes,
        0,
      );
      fetched.clear();
      await downloads.resume();

      expect(fetched.first, _episode.audioUrl);
      expect(downloads.infoFor(_item)?.isDone, isTrue);
    },
  );

  test(
    'on load, a cut download whose file is there: the file wins',
    () async {
      final done = manager(server());
      await done.download(_item);
      await db
          .into(db.downloads)
          .insert(
            DownloadsCompanion.insert(
              createdAt: DateTime(2026),
              episodeKey: _item.key.value,
              filePath: '${dir.path}/temp/x.part',
              status: DownloadStatus.downloading,
            ),
          );

      final downloads = manager(server());
      await downloads.load();
      fetched.clear();
      await downloads.resume();

      expect(fetched, isEmpty);
      expect(
        await db.select(db.downloads).get(),
        isEmpty,
      );
      expect(downloads.infoFor(_item)?.isDone, isTrue);
    },
  );

  test(
    'on load: the rows of the old private downloads go',
    () async {
      final downloads = manager(server(status: 404));
      await downloads.download(_item);
      await (db.update(db.downloads)).write(
        const DownloadsCompanion(
          status: Value(DownloadStatus.done),
        ),
      );

      await downloads.load();

      expect(downloads.infoFor(_item), isNull);
      expect(
        await db.select(db.downloads).get(),
        isEmpty,
      );
    },
  );

  test(
    'on load: the service that a closed app held stops',
    () async {
      final keepAlive = RecordingKeepAlive();
      await manager(server(), keepAlive: keepAlive).load();
      expect(keepAlive.calls, ['release']);
    },
  );
  test(
    'a download that ends during a full scan keeps its link and its '
    'file',
    () async {
      final gate = Completer<void>();
      final scanner = _GatedScanner(
        artworkCache: Directory('${dir.path}/art'),
        folder: access,
      );
      library = fakeLibrary(
        db: db,
        folder: MemoryFolderPreference(RootFolder(root)),
        folderAccess: access,
        scanner: scanner,
      );
      await library.init();
      final downloads = manager(server());

      // The scan lists the empty folder, then waits.
      scanner.gate = gate.future;
      final scan = library.rescan();
      await pumpEventQueue();
      final download = downloads.download(_item);
      await pumpEventQueue(times: 50);
      gate.complete();
      await Future.wait([scan, download]);

      expect(
        library.folderOf(_show.feedUrl),
        Uri.directory('$root/Show'),
      );
      expect(downloads.infoFor(_item)?.isDone, isTrue);
    },
  );

  test(
    'a delete goes on when one file is gone already',
    () async {
      await subscribe();
      final downloads = manager(server());
      final other = PodcastEpisode(_show, _numbered(2));
      await downloads.download(_item);
      await downloads.download(other);
      File('$root/Show/Episode 1.mp3').deleteSync();

      await downloads.deleteAll([_item, other]);

      expect(
        filesIn('$root/Show'),
        ['.podkast.json', 'cover.png'],
      );
      expect(downloads.all, isEmpty);
    },
  );

  test(
    'a cancel during the copy into the folder leaves no file',
    () async {
      final copying = Completer<void>();
      final copied = Completer<void>();
      access = _GatedFolderAccess(copying, copied.future);
      library = fakeLibrary(
        db: db,
        folder: MemoryFolderPreference(RootFolder(root)),
        folderAccess: access,
        scanner: LocalScanner(
          artworkCache: Directory('${dir.path}/art'),
          folder: access,
        ),
      );
      await library.init();
      final downloads = manager(server());

      final running = downloads.download(_item);
      await copying.future;
      await downloads.cancel(_item);
      copied.complete();
      await running;

      expect(
        filesIn('$root/Show'),
        isNot(contains('Episode 1.mp3')),
      );
      expect(downloads.all, isEmpty);
    },
  );

  test(
    'the linked folders stay the same map while the links do',
    () {
      expect(
        identical(
          library.linkedFolders,
          library.linkedFolders,
        ),
        isTrue,
      );
    },
  );
}

Episode _numbered(int i) {
  return Episode(
    audioUrl: AudioUrl(
      Uri.parse(
        'https://cdn.example.com/$i.mp3',
      ),
    ),
    guid: EpisodeId('ep-$i'),
    title: 'Episode $i',
  );
}
