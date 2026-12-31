import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/freshness.dart';
import 'package:podkast/src/library/subscriptions.dart';
import 'package:podkast/src/local/local_library.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/listening_history.dart';
import 'package:podkast/src/playback/queue_store.dart';
import 'package:shared_result/testing.dart';

import '../support/fake_artworks.dart';
import '../support/fake_folder.dart';
import '../support/fakes.dart';

void main() {
  late AppDatabase db;
  late DateTime now;

  setUp(() {
    db = memoryDatabase();
    now = DateTime(2026, 12, 14, 20);
  });
  tearDown(() => db.close());

  test(
    'scans the folder when it has the access',
    () async {
      final scanner = FakeScanner(shows: [localShow]);
      final library = fakeLibrary(db: db, scanner: scanner);

      await library.init();

      expect(library.folder, '/music/Podcasts');
      expect(library.access, LocalAccess.granted);
      expect(scanner.scanned, ['/music/Podcasts']);
      expect(library.shows, sameFeeds([localShow]));
      expect(library.folderMissing, isFalse);
    },
  );

  test(
    'uses the saved folder',
    () async {
      final scanner = FakeScanner();
      final library = fakeLibrary(
        db: db,
        folder: MemoryFolderPreference(RootFolder('/sdcard/Shows')),
        scanner: scanner,
      );

      await library.init();

      expect(library.folder, '/sdcard/Shows');
      expect(scanner.scanned, ['/sdcard/Shows']);
    },
  );

  test(
    'without a folder, nothing to scan',
    () async {
      final scanner = FakeScanner(shows: [localShow]);
      final folder = MemoryFolderPreference();
      final library = fakeLibrary(db: db, folder: folder, scanner: scanner);

      await library.init();
      await library.rescanIfStale();
      expect(library.folder, isNull);
      expect(library.access, LocalAccess.unknown);
      expect(scanner.scanned, isEmpty);

      await library.changeFolder(RootFolder('/music/Podcasts'));
      expect(folder.folder, '/music/Podcasts');
      expect(library.access, LocalAccess.granted);
      expect(library.shows, sameFeeds([localShow]));
    },
  );

  test(
    'a pick whose answer went with its engine: the start finds it',
    () async {
      final scanner = FakeScanner(shows: [localShow]);
      final folder = MemoryFolderPreference();
      final library = fakeLibrary(
        db: db,
        folder: folder,
        folderAccess: FakeFolderAccess()..kept = RootFolder('/music/Podcasts'),
        scanner: scanner,
      );

      await library.init();

      expect(library.folder, '/music/Podcasts');
      expect(folder.folder, '/music/Podcasts');
      expect(library.access, LocalAccess.granted);
      expect(library.shows, sameFeeds([localShow]));
    },
  );

  test(
    'a pick that ends after the start: a return to the app finds it',
    () async {
      final access = FakeFolderAccess();
      final library = fakeLibrary(
        db: db,
        folder: MemoryFolderPreference(),
        folderAccess: access,
        scanner: FakeScanner(shows: [localShow]),
      );
      await library.init();
      expect(library.folder, isNull);

      access.kept = RootFolder('/music/Podcasts');
      await library.rescanOnReturn();

      expect(library.folder, '/music/Podcasts');
      expect(library.shows, sameFeeds([localShow]));
    },
  );

  test(
    'a return to the app scans the folder only when it is old',
    () async {
      final scanner = FakeScanner(shows: [localShow]);
      final library = fakeLibrary(
        clock: () => now,
        db: db,
        scanner: scanner,
      );
      await library.init();

      await library.rescanOnReturn();
      expect(scanner.scanned, hasLength(1));

      now = now.add(MaxAge.device);
      await library.rescanOnReturn();
      expect(scanner.scanned, hasLength(2));
    },
  );

  test(
    'a return to the app during a stop keeps the folder away',
    () async {
      final library = fakeLibrary(
        db: db,
        folderAccess: FakeFolderAccess()..kept = RootFolder('/music/Podcasts'),
        scanner: FakeScanner(shows: [localShow]),
      );
      await library.init();

      final stop = library.stopUsingFolder();
      await library.findPicked();
      await stop;
      await library.findPicked();

      expect(library.folder, isNull);
      expect(library.shows, isNull);
    },
  );

  test(
    'two stops at once give the access back one time',
    () async {
      final access = FakeFolderAccess()..kept = RootFolder('/music/Podcasts');
      final library = fakeLibrary(
        db: db,
        folderAccess: access,
        scanner: FakeScanner(shows: [localShow]),
      );
      await library.init();

      final first = library.stopUsingFolder();
      final second = library.stopUsingFolder();
      await library.findPicked();
      await Future.wait([first, second]);

      expect(access.released, 1);
      expect(library.folder, isNull);
    },
  );

  test(
    'a start that finds a picked folder scans it one time',
    () async {
      final scanner = FakeScanner(shows: [localShow]);
      final library = fakeLibrary(
        db: db,
        folder: MemoryFolderPreference(),
        folderAccess: FakeFolderAccess()..kept = RootFolder('/music/Podcasts'),
        scanner: scanner,
      );

      await library.init();

      expect(scanner.scanned, ['/music/Podcasts']);
    },
  );

  test(
    'a folder in use is not replaced by the access of Android',
    () async {
      final scanner = FakeScanner();
      final library = fakeLibrary(
        db: db,
        folderAccess: FakeFolderAccess()..kept = RootFolder('/sdcard/Other'),
        scanner: scanner,
      );

      await library.init();
      await library.findPicked();

      expect(library.folder, '/music/Podcasts');
      expect(scanner.scanned, ['/music/Podcasts']);
    },
  );

  test(
    'the access taken back hides the shows, and they come back',
    () async {
      final access = FakeFolderAccess();
      final history = ListeningHistory(InMemoryProgressStore());
      final item = PodcastEpisode(
        localShow.podcast,
        localShow.episodes.single,
      );
      await history.record(
        item,
        position: const Duration(minutes: 3),
      );
      final library = fakeLibrary(
        clock: () => now,
        db: db,
        folderAccess: access,
        history: history,
        scanner: FakeScanner(shows: [localShow]),
      );
      await library.init();

      access.granted = false;
      now = now.add(MaxAge.device);
      await library.rescanIfStale();
      expect(library.access, LocalAccess.lost);
      expect(library.folderMissing, isFalse);
      expect(library.shows, isEmpty);

      // The user picks the same folder.
      access.granted = true;
      await library.changeFolder(RootFolder('/music/Podcasts'));
      expect(library.access, LocalAccess.granted);
      expect(library.shows, sameFeeds([localShow]));
      expect(history.progressOf(item), isNotNull);
    },
  );

  test(
    'the folder no more used: no access, no rows, the progress',
    () async {
      final access = FakeFolderAccess();
      final folder = MemoryFolderPreference(RootFolder('/music/Podcasts'));
      final history = ListeningHistory(InMemoryProgressStore());
      final item = PodcastEpisode(
        localShow.podcast,
        localShow.episodes.single,
      );
      await history.record(
        item,
        position: const Duration(minutes: 3),
      );
      final gone = <AudioUrl>{};
      final library = fakeLibrary(
        db: db,
        folder: folder,
        folderAccess: access,
        history: history,
        onFilesGone: (urls) async => gone.addAll(urls),
        scanner: FakeScanner(shows: [localShow]),
      );
      await library.init();

      await library.stopUsingFolder();

      expect(access.released, 1);
      expect(folder.folder, isNull);
      expect(
        (library.folder, library.shows),
        (null, null),
      );
      expect(gone, {item.episode.audioUrl});
      expect(
        await library.watch(localShow.podcast).first,
        isNull,
      );
      expect(history.progressOf(item), isNotNull);
    },
  );

  test(
    'two scans at the same time are one, a change starts another after '
    'it',
    () async {
      final scanner = FakeScanner(shows: [localShow]);
      final library = fakeLibrary(db: db, scanner: scanner);
      await library.init();
      scanner.scanned.clear();
      final gate = Completer<void>();
      scanner.slow = gate.future;

      final scans = [library.rescan(), library.rescan()];
      final after = library.rescanAfterChange();
      await pumpEventQueue();
      expect(scanner.scanned, hasLength(1));
      gate.complete();
      await Future.wait([...scans, after]);
      expect(scanner.scanned, hasLength(2));
      expect(library.isScanning, isFalse);
    },
  );

  test(
    'stopped during a scan, the folder does not come back',
    () async {
      final scanner = FakeScanner(shows: [localShow]);
      final library = fakeLibrary(db: db, scanner: scanner);
      await library.init();
      final gate = Completer<void>();
      scanner
        ..part = localShow
        ..slow = gate.future;
      final rescan = library.rescan();
      await pumpEventQueue();
      await library.stopUsingFolder();
      gate.complete();
      await rescan;

      expect(library.shows, isNull);
      expect(
        await library.watch(localShow.podcast).first,
        isNull,
      );
    },
  );

  test(
    'a save needs a folder that it can write in',
    () async {
      final root = Directory.systemTemp.createTempSync('podkast_folder_');
      addTearDown(() => root.deleteSync(recursive: true));
      final access = FakeFolderAccess();
      LocalLibrary library(String? path) {
        return fakeLibrary(
          db: db,
          folder: MemoryFolderPreference(RootFolder.tryParse(path)),
          folderAccess: access,
        );
      }

      Future<bool> canUse(String? path) async {
        final opened = library(path);
        await opened.loadFolder();
        return opened.canUseFolder();
      }

      expect(await canUse(root.path), isTrue);
      expect(
        await canUse('${root.path}/renamed'),
        isFalse,
      );
      expect(await canUse(null), isFalse);
      access.readOnly = true;
      expect(await canUse(root.path), isFalse);
    },
  );

  test(
    'stopped while Android answers, the access stays unknown',
    () async {
      final gate = Completer<void>();
      final access = FakeFolderAccess();
      final library = fakeLibrary(
        db: db,
        folderAccess: access,
        scanner: FakeScanner(shows: [localShow]),
      );
      await library.init();
      access.asking = gate.future;
      final rescan = library.rescan();
      await pumpEventQueue();
      await library.stopUsingFolder();
      gate.complete();
      await rescan;

      expect(library.access, LocalAccess.unknown);
      expect(library.shows, isNull);
    },
  );

  test(
    'a long scan keeps what it read before its end',
    () async {
      final scanner = FakeScanner(shows: [localShow])..part = localShow;
      final gate = Completer<void>();
      scanner.slow = gate.future;
      final library = fakeLibrary(db: db, scanner: scanner);
      final scan = library.init();
      await pumpEventQueue();

      expect(library.isScanning, isTrue);
      expect(library.shows, sameFeeds([localShow]));
      // Android stops the app here: the next scan knows the files.
      final next = FakeScanner(shows: [localShow]);
      await fakeLibrary(db: db, scanner: next).init();
      expect(
        next.knownSeen.single.files,
        hasLength(1),
      );

      gate.complete();
      await scan;
    },
  );

  test(
    'a player gets the address of the access, in the folder only',
    () async {
      final library = fakeLibrary(db: db);
      await library.loadFolder();
      AudioUrl played(String path) {
        return library.playableUrl(AudioUrl(Uri.file(path)));
      }

      expect(
        played('/music/Podcasts/A b/ep.mp3'),
        FakeFolderAccess.addressOf('/music/Podcasts/A b/ep.mp3'),
      );
      expect(
        played('/music/Podcasts2/ep.mp3').isFile,
        isTrue,
      );
      final online = AudioUrl(Uri.parse('https://example.com/ep.mp3'));
      expect(library.playableUrl(online), online);
    },
  );

  test(
    'reports a missing folder, then recovers on folder change',
    () async {
      final scanner = FakeScanner(
        missing: {'/music/Podcasts'},
        shows: [localShow, localShowIn('/music/Other')],
      );
      final folder = MemoryFolderPreference(RootFolder('/music/Podcasts'));
      final library = fakeLibrary(db: db, folder: folder, scanner: scanner);

      await library.init();
      expect(library.folderMissing, isTrue);
      expect(library.shows, isEmpty);

      await library.changeFolder(RootFolder('/music/Other'));
      expect(folder.folder, '/music/Other');
      expect(library.folderMissing, isFalse);
      expect(
        library.shows,
        sameFeeds([localShowIn('/music/Other')]),
      );
    },
  );

  group(
    'in the database',
    () {
      test(
        'shows the stored shows at once, before the scan',
        () async {
          await fakeLibrary(
            db: db,
            scanner: FakeScanner(shows: [localShow]),
          ).init();

          // Next start: the folder is slow to scan (here: unreachable).
          final library = fakeLibrary(
            db: db,
            scanner: FakeScanner(missing: {'/music/Podcasts'}),
          );
          final seen = <List<PodcastFeed>?>[];
          library.addListener(() => seen.add(library.shows));
          await library.init();

          expect(seen.first, sameFeeds([localShow]));
          // A missing folder keeps the rows: back once it's mounted again.
          expect(library.folderMissing, isTrue);
          expect(
            await library.watch(localShow.podcast).first,
            sameFeed(localShow),
          );
        },
      );

      test(
        'a show opens from its rows, and refreshing rescans it',
        () async {
          final scanner = FakeScanner(shows: [localShow]);
          final library = fakeLibrary(
            clock: () => now,
            db: db,
            scanner: scanner,
          );
          await library.init();
          expect(
            await library.watch(localShow.podcast).first,
            sameFeed(localShow),
          );

          final added = Episode(
            audioUrl: AudioUrl(
              Uri.file(
                '/music/Podcasts/Archive Talk/ep3.mp3',
              ),
            ),
            guid: EpisodeId('/music/Podcasts/Archive Talk/ep3.mp3'),
            title: 'Episode 3',
          );
          scanner.shows = [
            PodcastFeed(
              episodes: [added, ...localShow.episodes],
              podcast: localShow.podcast,
            ),
          ];
          now = now.add(MaxAge.device);
          valueOf(await library.refresh(localShow.podcast));

          final feed = await library.watch(localShow.podcast).first;
          expect(
            feed?.episodes.map((e) => e.title),
            [
              'Episode 3',
              'Old episode 2',
            ],
          );
          expect(
            library.shows?.single.episodes,
            hasLength(2),
          );

          await expectLater(
            library.refresh(dartPodcast),
            throwsArgumentError,
          );
        },
      );

      test(
        'tells the scanner what it read before',
        () async {
          final scanner = FakeScanner(shows: [localShow]);
          final library = fakeLibrary(db: db, scanner: scanner);
          await library.init();
          expect(scanner.knownSeen.single.files, isEmpty);

          await library.rescan();

          final known = scanner.knownSeen.last.files.single;
          expect(known.episode, localShow.episodes.single);
          expect(
            known.isCurrent(ByteSize.zero, DateTime(2026)),
            isTrue,
          );
        },
      );

      test(
        'a pull during the scan of the folder keeps the new order',
        () async {
          Episode episode(
            String name, {
            DateTime? date,
          }) {
            return Episode(
              audioUrl: AudioUrl(
                Uri.file(
                  '/music/Podcasts/Archive Talk/$name.mp3',
                ),
              ),
              guid: EpisodeId('/music/Podcasts/Archive Talk/$name.mp3'),
              publishedAt: date,
              title: name,
            );
          }

          PodcastFeed show(List<Episode> episodes) {
            return PodcastFeed(
              episodes: episodes,
              podcast: localShow.podcast,
            );
          }

          final scanner = FakeScanner(
            shows: [
              show([episode('a'), episode('b')]),
            ],
          );
          final library = fakeLibrary(db: db, scanner: scanner);
          await library.init();

          final gate = Completer<void>();
          scanner.slow = gate.future;
          final rescan = library.rescan();
          await pumpEventQueue();
          // The pull reads the dates: they change the order.
          scanner.shows = [
            show([
              episode('b', date: DateTime(2025, 3)),
              episode('a', date: DateTime(2024, 3)),
            ]),
          ];
          final pull = library.refresh(localShow.podcast, force: true);
          await pumpEventQueue();
          gate.complete();
          final (_, pulled) = await (rescan, pull).wait;
          valueOf(pulled);

          final feed = await library.watch(localShow.podcast).first;
          expect(
            feed?.episodes.map((e) => (e.title, e.publishedAt?.toLocal())),
            [
              ('b', DateTime(2025, 3)),
              ('a', DateTime(2024, 3)),
            ],
          );
        },
      );

      test(
        'a folder chosen during a scan is scanned, not the old one',
        () async {
          final scanner = FakeScanner(shows: [localShow, localShowIn('/music/Other')]);
          final library = fakeLibrary(db: db, scanner: scanner);
          await library.init();

          final gate = Completer<void>();
          scanner.slow = gate.future;
          final rescan = library.rescan();
          await pumpEventQueue();
          final change = library.changeFolder(RootFolder('/music/Other'));
          await pumpEventQueue();
          gate.complete();
          await (rescan, change).wait;

          expect(library.isScanning, isFalse);
          expect(
            library.shows,
            sameFeeds([localShowIn('/music/Other')]),
          );
          expect(
            await library.watch(localShow.podcast).first,
            isNull,
          );
        },
      );

      test(
        'a fresh show or folder is not scanned again, except on a pull',
        () async {
          final scanner = FakeScanner(shows: [localShow]);
          final library = fakeLibrary(
            clock: () => now,
            db: db,
            scanner: scanner,
          );
          await library.init();
          int scans() {
            return scanner.knownSeen.length;
          }

          expect(scans(), 1);

          now = now.add(MaxAge.device - const Duration(seconds: 1));
          valueOf(await library.refresh(localShow.podcast));
          await library.rescanIfStale();
          expect(scans(), 1);
          valueOf(await library.refresh(localShow.podcast, force: true));
          expect(scans(), 2);

          // The show was just read, but not the whole folder.
          now = now.add(const Duration(seconds: 1));
          valueOf(await library.refresh(localShow.podcast));
          expect(scans(), 2);
          await library.rescanIfStale();
          expect(scans(), 3);

          now = now.add(MaxAge.device);
          valueOf(await library.refresh(localShow.podcast));
          expect(scans(), 4);
        },
      );

      test(
        'the folder was missing: the next return to the app scans',
        () async {
          final scanner = FakeScanner(shows: [localShow]);
          final library = fakeLibrary(
            clock: () => now,
            db: db,
            scanner: scanner,
          );
          await library.init();
          scanner.missing = {'/music/Podcasts'};
          await library.rescan();
          expect(library.folderMissing, isTrue);

          scanner.missing = {};
          await library.rescanIfStale();
          expect(library.folderMissing, isFalse);
        },
      );

      test(
        'each scan checks the cover, also when no audio file changed',
        () async {
          final cover = ArtworkUrl(
            Uri.file(
              '/music/Podcasts/Archive Talk/cover.jpg',
            ),
          );
          final show = PodcastFeed(
            episodes: localShow.episodes,
            podcast: Podcast(
              artworkUrl: cover,
              feedUrl: localShow.podcast.feedUrl,
              title: localShow.podcast.title,
            ),
          );
          final artworks = FakeArtworks();
          final library = fakeLibrary(
            artworks: artworks,
            db: db,
            scanner: FakeScanner(shows: [show]),
          );
          await library.init();
          expect(
            artworks.checks,
            [ArtworkCheck(force: true, url: cover)],
          );
          valueOf(await library.refresh(show.podcast, force: true));
          expect(artworks.checks, hasLength(2));
        },
      );

      test(
        'only a forced refresh reads the known files again',
        () async {
          final scanner = FakeScanner(shows: [localShow]);
          final library = fakeLibrary(
            clock: () => now,
            db: db,
            scanner: scanner,
          );
          await library.init();
          now = now.add(MaxAge.device);

          // The page opens, then a pull comes before the end of its scan.
          final gate = Completer<void>();
          scanner.slow = gate.future;
          final opened = library.refresh(localShow.podcast);
          await pumpEventQueue();
          final episode = localShow.episodes.single;
          scanner.shows = [
            PodcastFeed(
              episodes: [
                Episode(
                  audioUrl: episode.audioUrl,
                  guid: episode.guid,
                  publishedAt: DateTime(2024, 3, 10),
                  title: episode.title,
                ),
              ],
              podcast: localShow.podcast,
            ),
          ];
          final pull = library.refresh(localShow.podcast, force: true);
          await pumpEventQueue();
          gate.complete();
          final (_, pulled) = await (opened, pull).wait;
          valueOf(pulled);

          // Known for its tags, but read again.
          expect(
            [
              for (final known in scanner.knownSeen.sublist(1)) known.files.single.modified.millisecondsSinceEpoch == 0,
            ],
            [false, true],
          );
          final feed = await library.watch(localShow.podcast).first;
          expect(
            feed?.episodes.single.publishedAt?.toLocal(),
            DateTime(2024, 3, 10),
          );
        },
      );

      test(
        'an unchanged rescan writes nothing',
        () async {
          final library = fakeLibrary(
            db: db,
            scanner: FakeScanner(shows: [localShow]),
          );
          await library.init();
          final updates = <Object>[];
          final subscription = db
              .tableUpdates(
                TableUpdateQuery.onAllTables(
                  [db.episodes, db.podcasts],
                ),
              )
              .listen(updates.add);
          addTearDown(subscription.cancel);

          await library.rescan();
          await pumpEventQueue();

          expect(updates, isEmpty);
        },
      );

      test(
        'a show deleted from the folder is deleted',
        () async {
          final scanner = FakeScanner(shows: [localShow]);
          final library = fakeLibrary(db: db, scanner: scanner);
          await library.init();

          scanner.shows = [];
          await library.rescan();

          expect(library.shows, isEmpty);
          expect(
            await library.watch(localShow.podcast).first,
            isNull,
          );
          expect(
            await db.select(db.localFiles).get(),
            isEmpty,
          );
        },
      );

      test(
        'changing folders forgets the old rows, not the progress',
        () async {
          final history = ListeningHistory(InMemoryProgressStore());
          final episode = localShow.episodes.single;
          await history.record(
            PodcastEpisode(localShow.podcast, episode),
            position: const Duration(minutes: 3),
          );
          final library = fakeLibrary(
            db: db,
            history: history,
            scanner: FakeScanner(shows: [localShow]),
          );
          await library.init();

          await library.changeFolder(RootFolder('/music/Other'));

          expect(
            await library.watch(localShow.podcast).first,
            isNull,
          );
          expect(
            history.progressOf(
              PodcastEpisode(
                localShow.podcast,
                episode,
              ),
            ),
            isNotNull,
          );
        },
      );

      test(
        'changing folders keeps the episode in the player',
        () async {
          final library = fakeLibrary(
            db: db,
            scanner: FakeScanner(shows: [localShow]),
          );
          await library.init();
          final queued = PodcastEpisode(
            localShow.podcast,
            localShow.episodes.single,
          );
          await DatabaseQueueStore(db).saveCurrent(queued);

          await library.changeFolder(RootFolder('/music/Other'));

          expect(
            await DatabaseQueueStore(db).loadCurrent(),
            queued,
          );
          // Not listed among the new folder's shows.
          expect(
            library.shows,
            isNot(contains(sameFeed(localShow))),
          );
        },
      );

      test(
        'survive the startup cleanup of unfollowed feeds',
        () async {
          await fakeLibrary(
            db: db,
            scanner: FakeScanner(shows: [localShow]),
          ).init();

          await SubscriptionStore(db).load();

          expect(
            await db.select(db.podcasts).get(),
            hasLength(1),
          );
        },
      );

      test(
        'the listening summary comes from the database',
        () async {
          final history = ListeningHistory(DatabaseProgressStore(db));
          await history.load();
          final library = fakeLibrary(
            db: db,
            history: history,
            scanner: FakeScanner(shows: [localShow]),
          );
          await library.init();

          await history.markPlayed(
            PodcastEpisode(
              localShow.podcast,
              localShow.episodes.single,
            ),
          );
          final stats = await library.watchStats(localShow.podcast).first;

          expect(stats.total, 1);
          expect(stats.played, 1);
          expect(stats.left, Duration.zero);
        },
      );
    },
  );

  group(
    'deleted local files',
    () {
      final kept = localShow.episodes.single;
      final deleted = Episode(
        audioUrl: AudioUrl(
          Uri.file(
            '/music/Podcasts/Archive Talk/deleted.mp3',
          ),
        ),
        guid: EpisodeId('/music/Podcasts/Archive Talk/deleted.mp3'),
        title: 'Deleted',
      );
      final otherShow = Podcast(
        feedUrl: FeedUrl(Uri.directory('/music/Other/Elsewhere')),
        title: 'Elsewhere',
      );
      final otherFile = Episode(
        audioUrl: AudioUrl(
          Uri.file(
            '/music/Other/Elsewhere/ep.mp3',
          ),
        ),
        guid: EpisodeId('/music/Other/Elsewhere/ep.mp3'),
        title: 'Other folder',
      );
      final goneShow = Podcast(
        feedUrl: FeedUrl(Uri.directory('/music/Podcasts/Gone')),
        title: 'Gone',
      );
      final goneFile = Episode(
        audioUrl: AudioUrl(Uri.file('/music/Podcasts/Gone/ep.mp3')),
        guid: EpisodeId('/music/Podcasts/Gone/ep.mp3'),
        title: 'Whole show deleted',
      );

      Future<ListeningHistory> seededHistory() async {
        final history = ListeningHistory(InMemoryProgressStore());
        const at = Duration(minutes: 3);
        await history.record(
          PodcastEpisode(localShow.podcast, kept),
          position: at,
        );
        await history.record(
          PodcastEpisode(localShow.podcast, deleted),
          position: at,
        );
        await history.record(
          PodcastEpisode(goneShow, goneFile),
          position: at,
        );
        await history.record(
          PodcastEpisode(otherShow, otherFile),
          position: at,
        );
        await history.record(
          PodcastEpisode(dartPodcast, nullSafetyEpisode),
          position: at,
        );
        return history;
      }

      test(
        'lose their progress after a folder scan',
        () async {
          final history = await seededHistory();
          final library = fakeLibrary(
            db: db,
            history: history,
            scanner: FakeScanner(shows: [localShow]),
          );

          await library.init();

          expect(
            history.progressOf(
              PodcastEpisode(
                localShow.podcast,
                deleted,
              ),
            ),
            isNull,
          );
          expect(
            history.progressOf(PodcastEpisode(goneShow, goneFile)),
            isNull,
          );
          // Still on disk, outside the scanned folder, or online: kept.
          expect(
            history.progressOf(PodcastEpisode(localShow.podcast, kept)),
            isNotNull,
          );
          expect(
            history.progressOf(PodcastEpisode(otherShow, otherFile)),
            isNotNull,
          );
          expect(
            history.progressOf(
              PodcastEpisode(
                dartPodcast,
                nullSafetyEpisode,
              ),
            ),
            isNotNull,
          );
          expect(history.length, 3);
        },
      );

      test(
        'keep it when the folder is missing',
        () async {
          final history = await seededHistory();
          final library = fakeLibrary(
            db: db,
            history: history,
            scanner: FakeScanner(missing: {'/music/Podcasts'}),
          );

          await library.init();

          expect(library.folderMissing, isTrue);
          expect(history.length, 5);
        },
      );

      test(
        'after refreshing a single show, only in that show',
        () async {
          final history = await seededHistory();
          final library = fakeLibrary(
            db: db,
            history: history,
            scanner: FakeScanner(shows: [localShow]),
          );
          // No scan at startup: only the show's.
          await library.loadFolder();
          expect(history.length, 5);

          final folder = localShow.podcast.feedUrl.folder ?? fail('The show has a folder');
          valueOf(await library.scanShow(folder));

          expect(
            history.progressOf(
              PodcastEpisode(
                localShow.podcast,
                deleted,
              ),
            ),
            isNull,
          );
          expect(
            history.progressOf(PodcastEpisode(goneShow, goneFile)),
            isNotNull,
          );
          expect(history.length, 4);
        },
      );

      test(
        'leave the queue',
        () async {
          final scanner = FakeScanner(
            shows: [
              PodcastFeed(
                episodes: [deleted, ...localShow.episodes],
                podcast: localShow.podcast,
              ),
            ],
          );
          final gone = <AudioUrl>{};
          final library = fakeLibrary(
            db: db,
            onFilesGone: (urls) async => gone.addAll(urls),
            scanner: scanner,
          );
          await library.init();
          expect(gone, isEmpty);

          scanner.shows = [localShow];
          await library.rescan();

          expect(gone, {deleted.audioUrl});
        },
      );
    },
  );
}
