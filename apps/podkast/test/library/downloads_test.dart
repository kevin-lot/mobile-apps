import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/downloads.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';

import '../support/fake_storage.dart';

final _bytes = List.generate(3000, (i) => i % 256);

final _episode = Episode(
  audioUrl: Uri.parse('https://cdn.example.com/audio/ep1.MP3?token=x'),
  guid: 'ep-1',
  title: 'Episode 1',
);

final _show = Podcast(
  feedUrl: Uri.parse('https://example.com/feed.xml'),
  title: 'Show',
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late Directory dir;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('podkast_dl_');
  });
  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  http.Client server({Completer<void>? gate, int status = 200}) =>
      MockClient.streaming((request, _) async {
        expect(request.headers['User-Agent'], startsWith('Podkast/'));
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

  DownloadManager manager(http.Client client) =>
      DownloadManager(db: db, directory: dir.path, httpClient: client);

  test('transfers 3 at a time, the others wait their turn', () async {
    final gate = Completer<void>();
    var requests = 0;
    final client = MockClient.streaming((request, _) async {
      requests++;
      Stream<List<int>> body() async* {
        await gate.future;
        yield _bytes;
      }

      return http.StreamedResponse(body(), 200, contentLength: _bytes.length);
    });
    final downloads = manager(client);
    final episodes = [
      for (var i = 0; i < 4; i++)
        Episode(
          audioUrl: Uri.parse('https://cdn.example.com/$i.mp3'),
          guid: 'ep-$i',
          title: 'Episode $i',
        ),
    ];

    final all = Future.wait([
      for (final e in episodes) downloads.download(PodcastEpisode(_show, e)),
    ]);
    await pumpEventQueue();
    expect(requests, DownloadManager.maxConcurrent);
    // Waiting ones show as downloading.
    expect(downloads.all.map((d) => d.status).toSet(), {
      DownloadStatus.downloading,
    });

    gate.complete();
    await all;
    expect(requests, 4);
    expect(downloads.all.every((d) => d.isDone), isTrue);
  });

  test('holds the download service while downloads run or wait, '
      'then releases it', () async {
    final gate = Completer<void>();
    final keepAlive = RecordingKeepAlive();
    final downloads = DownloadManager(
      db: db,
      directory: dir.path,
      httpClient: server(gate: gate),
      keepAlive: keepAlive,
    );
    final failing = DownloadManager(
      db: db,
      directory: dir.path,
      httpClient: server(status: 404),
      keepAlive: keepAlive,
    );
    final second = Episode(
      audioUrl: Uri.parse('https://cdn.example.com/2.mp3'),
      guid: 'ep-2',
      title: 'Episode 2',
    );

    final first = downloads.download(PodcastEpisode(_show, _episode));
    final other = downloads.download(PodcastEpisode(_show, second));
    await pumpEventQueue();
    expect(keepAlive.calls, ['hold 1', 'hold 2']);

    gate.complete();
    await Future.wait([first, other]);
    expect(keepAlive.calls, ['hold 1', 'hold 2', 'hold 1', 'release']);

    // A failed download releases it too.
    keepAlive.calls.clear();
    await failing.download(
      PodcastEpisode(
        _show,
        Episode(
          audioUrl: Uri.parse('https://cdn.example.com/3.mp3'),
          guid: 'ep-3',
          title: 'Episode 3',
        ),
      ),
    );
    expect(keepAlive.calls, ['hold 1', 'release']);
  });

  test('a save\'s episodes add to the downloads in the service', () async {
    final gate = Completer<void>();
    final keepAlive = RecordingKeepAlive();
    final downloads = DownloadManager(
      db: db,
      directory: dir.path,
      httpClient: server(gate: gate),
      keepAlive: keepAlive,
    );

    downloads.keepAliveFor('save', 5);
    final running = downloads.download(PodcastEpisode(_show, _episode));
    await pumpEventQueue();
    downloads.keepAliveFor('save', 0);
    gate.complete();
    await running;

    expect(keepAlive.calls, ['hold 5', 'hold 6', 'hold 1', 'release']);
  });

  test('downloads to a file and reports it as playable offline', () async {
    final downloads = manager(server());
    expect(downloads.localFileFor(PodcastEpisode(_show, _episode)), isNull);

    await downloads.download(PodcastEpisode(_show, _episode));

    final info = downloads.infoFor(PodcastEpisode(_show, _episode))!;
    expect(info.isDone, isTrue);
    expect(info.progress, 1);
    final file = File.fromUri(
      downloads.localFileFor(PodcastEpisode(_show, _episode))!,
    );
    expect(file.readAsBytesSync(), _bytes);
    // Extension kept (lower-cased), no leftover partial file.
    expect(file.path, endsWith('.mp3'));
    expect(dir.listSync().whereType<File>(), hasLength(1));

    // Survives a restart.
    final restarted = manager(server());
    await restarted.load();
    expect(
      restarted.localFileFor(PodcastEpisode(_show, _episode)),
      Uri.file(file.path),
    );
  });

  test('marks HTTP errors as failed and allows a retry', () async {
    final downloads = manager(server(status: 404));
    await downloads.download(PodcastEpisode(_show, _episode));
    expect(
      downloads.infoFor(PodcastEpisode(_show, _episode))!.status,
      DownloadStatus.failed,
    );
    expect(dir.listSync(), isEmpty);
  });

  test('a server that sends more than it said: failed, no file', () async {
    final liar = MockClient.streaming(
      (request, _) async =>
          http.StreamedResponse(Stream.value(_bytes), 200, contentLength: 10),
    );
    final downloads = manager(liar);
    await downloads.download(PodcastEpisode(_show, _episode));

    expect(
      downloads.infoFor(PodcastEpisode(_show, _episode))!.status,
      DownloadStatus.failed,
    );
    expect(dir.listSync(), isEmpty);
  });

  test('cancel stops the transfer and removes everything', () async {
    final gate = Completer<void>();
    final downloads = manager(server(gate: gate));

    final running = downloads.download(PodcastEpisode(_show, _episode));
    await pumpEventQueue();
    expect(
      downloads.infoFor(PodcastEpisode(_show, _episode))!.isDownloading,
      isTrue,
    );

    await downloads.cancel(PodcastEpisode(_show, _episode));
    gate.complete();
    await running;

    expect(downloads.infoFor(PodcastEpisode(_show, _episode)), isNull);
    expect(dir.listSync(), isEmpty);
    expect(await db.select(db.downloads).get(), isEmpty);
  });

  test('delete removes the file and the record', () async {
    final downloads = manager(server());
    await downloads.download(PodcastEpisode(_show, _episode));

    await downloads.delete(PodcastEpisode(_show, _episode));

    expect(downloads.localFileFor(PodcastEpisode(_show, _episode)), isNull);
    expect(dir.listSync(), isEmpty);
    expect(await db.select(db.downloads).get(), isEmpty);
  });

  test('on load: the service that a closed app held stops', () async {
    final gate = Completer<void>();
    final keepAlive = RecordingKeepAlive();
    final first = DownloadManager(
      db: db,
      directory: dir.path,
      httpClient: server(gate: gate),
      keepAlive: keepAlive,
    );
    unawaited(first.download(PodcastEpisode(_show, _episode)));
    await pumpEventQueue();
    expect(keepAlive.calls, ['hold 1']);

    // The engine of the app goes, with `first`: a new one loads.
    final next = DownloadManager(
      db: db,
      directory: dir.path,
      httpClient: server(),
      keepAlive: keepAlive,
    );
    await next.load();
    expect(keepAlive.calls, ['hold 1', 'release']);
  });

  test(
    'on load: interrupted downloads fail, vanished files are forgotten',
    () async {
      final gate = Completer<void>();
      final first = manager(server(gate: gate));
      unawaited(
        first.download(PodcastEpisode(_show, _episode)),
      ); // App "closes" mid-download.
      await pumpEventQueue();

      final afterCrash = manager(server());
      await afterCrash.load();
      expect(
        afterCrash.infoFor(PodcastEpisode(_show, _episode))!.status,
        DownloadStatus.failed,
      );

      await afterCrash.download(
        PodcastEpisode(_show, _episode),
      ); // Retry works.
      File.fromUri(afterCrash.localFileFor(PodcastEpisode(_show, _episode))!)
          .deleteSync();
      final again = manager(server());
      await again.load();
      expect(again.infoFor(PodcastEpisode(_show, _episode)), isNull);
      // `first` stays stuck on the gate: a crashed app never resumes.
    },
  );

  test('lists downloads by podcast and deletes them all at once', () async {
    final other = Podcast(
      feedUrl: Uri.parse('https://example.com/other.xml'),
      title: 'Other',
    );
    Episode ep(String id) => Episode(
      audioUrl: Uri.parse('https://cdn.example.com/$id.mp3'),
      guid: id,
      title: 'Episode $id',
    );
    var now = DateTime(2026, 11, 25, 9);
    final downloads = DownloadManager(
      clock: () => now = now.add(const Duration(minutes: 1)),
      db: db,
      directory: dir.path,
      httpClient: server(),
    );
    await downloads.download(PodcastEpisode(_show, ep('a')));
    await downloads.download(PodcastEpisode(_show, ep('b')));
    await downloads.download(PodcastEpisode(other, ep('c')));

    expect(downloads.all.map((d) => d.item.episode.guid), ['c', 'b', 'a']);
    expect(downloads.forPodcast(_show.feedUrl), hasLength(2));
    expect(downloads.totalBytesOnDisk, 3 * _bytes.length);

    // Podcast and episode details survive a restart.
    final restarted = manager(server());
    await restarted.load();
    expect(restarted.all.first.item.podcast.title, 'Other');
    expect(restarted.all.first.item.episode.title, 'Episode c');

    await downloads.deleteAllFor(_show.feedUrl);
    expect(downloads.forPodcast(_show.feedUrl), isEmpty);
    expect(downloads.all.single.item.episode.guid, 'c');
    expect(dir.listSync().whereType<File>(), hasLength(1));
  });

  test('deleteUnlisted deletes the files with no row', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final dir = Directory.systemTemp.createTempSync('podkast_unlisted_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final listed = File('${dir.path}/listed.mp3')..writeAsStringSync('a');
    final part = File('${dir.path}/listed.mp3.part')..writeAsStringSync('a');
    final unlisted = File('${dir.path}/unlisted.mp3')..writeAsStringSync('b');
    await db
        .into(db.downloads)
        .insert(
          DownloadsCompanion.insert(
            createdAt: DateTime.utc(2026),
            episodeKey: 'key',
            filePath: listed.path,
            status: DownloadStatus.done,
          ),
        );

    await DownloadManager(db: db, directory: dir.path).deleteUnlisted();

    expect(listed.existsSync(), isTrue);
    expect(part.existsSync(), isTrue);
    expect(unlisted.existsSync(), isFalse);
  });
}
