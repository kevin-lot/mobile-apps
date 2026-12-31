import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/stored_feeds.dart';
import 'package:podkast/src/local/folder_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/chapter.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/player_chapters.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';

import '../support/fakes.dart';

const _inFeed = [Chapter(start: Duration.zero, title: 'Podlove')];
const _inFile = [Chapter(start: Duration.zero, title: 'ID3')];
const _inJson = [Chapter(start: Duration.zero, title: 'JSON')];
const _newInFeed = [
  Chapter(
    start: Duration.zero,
    title: 'New Podlove',
  ),
];

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late FakeChaptersFetcher network;
  late List<String> filesRead;
  AudioUrl? downloaded;

  final episode = Episode(
    audioUrl: nullSafetyEpisode.audioUrl,
    chapters: _inFeed,
    chaptersUrl: ChaptersUrl(Uri.parse('https://example.com/1.json')),
    guid: nullSafetyEpisode.guid,
    title: nullSafetyEpisode.title,
  );
  final item = PodcastEpisode(dartPodcast, episode);

  PlayerChapters chapters({List<Chapter> inFile = _inFile}) {
    return PlayerChapters(
      audioUriFor: (item) => downloaded ?? item.episode.audioUrl,
      db: db,
      fetcher: network,
      readFile: (audio) async {
        filesRead.add(audio.value.toFilePath());
        return Ok(inFile);
      },
    );
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    network = FakeChaptersFetcher(chapters: _inJson);
    filesRead = [];
    downloaded = null;
    await StoredFeeds(db).keep(PodcastEpisode(dartPodcast, episode));
  });
  tearDown(() => db.close());

  test(
    'streamed: the chapters file first, read once',
    () async {
      expect(await chapters().load(item), _inJson);
      expect(await chapters().load(item), _inJson);
      expect(network.asked, [episode.chaptersUrl]);
      expect(filesRead, isEmpty);
    },
  );

  test(
    'two loads during one download share it',
    () async {
      final server = Completer<void>();
      network.slow = server.future;
      final store = chapters();
      final first = store.load(item);
      final second = store.load(item);
      await pumpEventQueue();
      server.complete();
      expect(await first, _inJson);
      expect(await second, _inJson);
      expect(network.asked, hasLength(1));

      // Done: the next load reads the stored chapters.
      expect(await store.load(item), _inJson);
      expect(network.asked, hasLength(1));
    },
  );

  test(
    'the chapters file fails: the feed chapters, and a new try at the '
    'next play',
    () async {
      network.offline = true;
      expect(await chapters().load(item), _inFeed);
      network.offline = false;
      expect(await chapters().load(item), _inJson);
      expect(network.asked, hasLength(2));
    },
  );

  test(
    'an empty chapters file: the feed chapters, and a new try at the '
    'next play',
    () async {
      network.chapters = const [];
      expect(await chapters().load(item), _inFeed);
      expect(await chapters().load(item), _inFeed);
      expect(network.asked, hasLength(2));
    },
  );

  test(
    'the stored row wins over the episode in the player',
    () async {
      await db
          .update(db.episodes)
          .write(
            EpisodesCompanion(
              chapters: Value(encodeChapters(_newInFeed)),
              chaptersUrl: const Value(null),
            ),
          );
      expect(await chapters().load(item), _newInFeed);
      expect(network.asked, isEmpty);
    },
  );

  test(
    'downloaded: the chapters of the file first',
    () async {
      downloaded = AudioUrl(Uri.file('/data/downloads/1.mp3'));
      expect(await chapters().load(item), _inFile);
      expect(filesRead, ['/data/downloads/1.mp3']);
      expect(network.asked, isEmpty);

      // A file without chapters: the chapters file, then the feed.
      expect(
        await chapters(inFile: const []).load(item),
        _inJson,
      );
    },
  );

  test(
    'follows the player, and drops the chapters of the episode before',
    () async {
      final nowPlaying = ValueNotifier<PodcastEpisode?>(null);
      final store = chapters()..follow(nowPlaying);
      expect(store.chapters.value, isEmpty);

      downloaded = AudioUrl(Uri.file('/data/downloads/1.mp3'));
      nowPlaying.value = item;
      await pumpEventQueue();
      expect(store.chapters.value, _inFile);

      nowPlaying.value = null;
      expect(store.chapters.value, isEmpty);
    },
  );

  test(
    'a read of the feed that changes the chapters shows them',
    () async {
      final nowPlaying = ValueNotifier<PodcastEpisode?>(item);
      network.offline = true;
      final store = chapters()..follow(nowPlaying);
      await pumpEventQueue();
      expect(store.chapters.value, _inFeed);

      await db
          .update(db.episodes)
          .write(
            EpisodesCompanion(
              chapters: Value(
                encodeChapters(_newInFeed),
              ),
            ),
          );
      await pumpEventQueue();
      expect(store.chapters.value, _newInFeed);
    },
  );

  test(
    'a slow load that ends last does not replace a newer one',
    () async {
      final slow = Completer<Result<List<Chapter>, FolderFailure>>();
      final nowPlaying = ValueNotifier<PodcastEpisode?>(item);
      var reads = 0;
      final downloaded = AudioUrl(Uri.file('/data/downloads/1.mp3'));
      final store = PlayerChapters(
        audioUriFor: (_) => downloaded,
        db: db,
        fetcher: network,
        readFile: (_) {
          reads++;
          return reads == 1 ? slow.future : Future.value(const Ok(_inFile));
        },
      )..follow(nowPlaying);
      await pumpEventQueue();

      // A read of the feed reloads; this load ends first.
      await db
          .update(db.episodes)
          .write(
            EpisodesCompanion(
              chapters: Value(
                encodeChapters(_newInFeed),
              ),
            ),
          );
      await pumpEventQueue();
      expect(store.chapters.value, _inFile);

      slow.complete(
        const Ok(
          [Chapter(start: Duration.zero, title: 'Old')],
        ),
      );
      await pumpEventQueue();
      expect(store.chapters.value, _inFile);
    },
  );

  test(
    'on a Cast speaker, a downloaded episode takes the chapters of the '
    'feed: the speaker streams from the server',
    () async {
      final caster = FakeCaster();
      final nowPlaying = ValueNotifier<PodcastEpisode?>(item);
      downloaded = AudioUrl(Uri.file('/data/downloads/1.mp3'));
      final store = chapters()..follow(nowPlaying, caster: caster);
      await pumpEventQueue();
      expect(store.chapters.value, _inFile);

      valueOf(
        await caster.cast(
          caster.speakers.single,
          item,
          Duration.zero,
        ),
      );
      await pumpEventQueue();
      expect(store.chapters.value, _inJson);

      await caster.stopCasting();
      await pumpEventQueue();
      expect(store.chapters.value, _inFile);
      expect(network.asked, hasLength(1));
    },
  );

  test(
    'a file that does not open: the chapters file next',
    () async {
      final nowPlaying = ValueNotifier<PodcastEpisode?>(item);
      final store = PlayerChapters(
        audioUriFor: (_) => AudioUrl(Uri.file('/data/downloads/1.mp3')),
        db: db,
        fetcher: network,
        readFile: (_) async => const Err(FolderMissing('1.mp3')),
      )..follow(nowPlaying);
      await pumpEventQueue();
      expect(store.chapters.value, _inJson);
    },
  );
}
