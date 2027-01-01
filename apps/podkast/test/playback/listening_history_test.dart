import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/listening_history.dart';

final _episode = Episode(
  audioUrl: AudioUrl(Uri.parse('https://example.com/1.mp3')),
  duration: const Duration(minutes: 30),
  guid: EpisodeId('ep-1'),
  title: 'Episode 1',
);

final _now = DateTime.utc(2026, 11, 24, 12);

final _podcast = Podcast(
  feedUrl: FeedUrl(
    Uri.parse(
      'https://example.com/feed.xml',
    ),
  ),
  title: 'Show',
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  group(
    'EpisodeProgress',
    () {
      test(
        'resumes only from a meaningful, unfinished position',
        () {
          expect(_progress(2).resumePosition, isNull);
          expect(
            _progress(600).resumePosition,
            const Duration(minutes: 10),
          );
          expect(
            _progress(1795, completed: true).resumePosition,
            isNull,
          );
          expect(
            _progress(600, completed: true).resumePosition,
            isNull,
          );
          expect(
            _progress(600, durationSeconds: null).resumePosition,
            const Duration(minutes: 10),
          );
        },
      );

      test(
        '"finished" is the stored state, not derived',
        () {
          expect(_progress(900).isFinished, isFalse);
          expect(_progress(900).fraction, 0.5);
          // Near the end but not stored as finished: still in progress.
          expect(_progress(1791).isFinished, isFalse);
          expect(
            _progress(1791, completed: true).isFinished,
            isTrue,
          );
          expect(
            _progress(1791, completed: true).fraction,
            1,
          );
          expect(
            _progress(900, durationSeconds: null).fraction,
            isNull,
          );
          expect(
            EpisodeProgress.reachedEnd(
              duration: const Duration(seconds: 1800),
              position: const Duration(seconds: 1791),
            ),
            isTrue,
          );
        },
      );
    },
  );

  group(
    'ListeningHistory',
    () {
      test(
        'records, notifies and persists',
        () async {
          final store = InMemoryProgressStore();
          final history = ListeningHistory(store, clock: () => _now);
          var notified = 0;
          history.addListener(() => notified++);

          await history.record(
            PodcastEpisode(_podcast, _episode),
            position: const Duration(minutes: 5),
          );

          final key = PodcastEpisode(_podcast, _episode).key;
          expect(key, 'https://example.com/feed.xml#ep-1');
          expect(store.entries[key], _progress(300));
          expect(
            history.progressOf(PodcastEpisode(_podcast, _episode)),
            _progress(300),
          );
          expect(notified, 1);

          // Recording the same position again is a no-op.
          await history.record(
            PodcastEpisode(_podcast, _episode),
            position: const Duration(minutes: 5),
          );
          expect(notified, 1);
        },
      );

      test(
        'loads saved progress without clobbering newer entries',
        () async {
          final key = PodcastEpisode(_podcast, _episode).key;
          final other = EpisodeKey(_podcast.feedUrl, EpisodeId('ep-2'));
          final store = InMemoryProgressStore({
            key: _progress(60),
            other: _progress(120),
          });
          final history = ListeningHistory(store, clock: () => _now);

          // Recorded while load() was still in flight.
          await history.record(
            PodcastEpisode(_podcast, _episode),
            position: const Duration(minutes: 9),
          );
          await history.load();

          expect(
            history.progressOf(PodcastEpisode(_podcast, _episode)),
            _progress(540),
          );
          expect(
            history.progressOf(
              PodcastEpisode(
                _podcast,
                Episode(
                  audioUrl: _episode.audioUrl,
                  guid: EpisodeId('ep-2'),
                  title: '',
                ),
              ),
            ),
            _progress(120),
          );
        },
      );
      test(
        'forgets the least recently updated episodes beyond the limit',
        () async {
          final store = InMemoryProgressStore();
          var now = _now;
          final history = ListeningHistory(
            store,
            clock: () => now = now.add(const Duration(minutes: 1)),
            maxEntries: 3,
          );
          Episode ep(String idText) {
            return Episode(
              audioUrl: _episode.audioUrl,
              guid: EpisodeId(idText),
              title: idText,
            );
          }

          for (final id in ['a', 'b', 'c']) {
            await history.record(
              PodcastEpisode(_podcast, ep(id)),
              position: const Duration(minutes: 1),
            );
          }
          // Listening to "a" again makes "b" the oldest.
          await history.record(
            PodcastEpisode(_podcast, ep('a')),
            position: const Duration(minutes: 2),
          );
          await history.record(
            PodcastEpisode(_podcast, ep('d')),
            position: const Duration(minutes: 1),
          );

          expect(history.length, 3);
          expect(
            history.progressOf(PodcastEpisode(_podcast, ep('b'))),
            isNull,
          );
          for (final id in ['a', 'c', 'd']) {
            expect(
              history.progressOf(PodcastEpisode(_podcast, ep(id))),
              isNotNull,
              reason: id,
            );
          }
          expect(
            store.entries.keys,
            unorderedEquals(['a', 'c', 'd'].map((idText) => '${_podcast.feedUrl}#$idText')),
          );
        },
      );

      test(
        'trims an oversized saved history on load',
        () async {
          final store = InMemoryProgressStore({
            for (var i = 0; i < 5; i++)
              EpisodeKey.stored('feed#k$i'): EpisodeProgress(
                position: const Duration(minutes: 1),
                updatedAt: _now.add(Duration(days: i)),
              ),
          });
          final history = ListeningHistory(store, maxEntries: 2);

          await history.load();

          expect(history.length, 2);
          expect(
            store.entries.keys,
            unorderedEquals(['feed#k3', 'feed#k4']),
          );
        },
      );

      test(
        'forgetWhere removes matching episodes by their key',
        () async {
          final store = InMemoryProgressStore();
          final history = ListeningHistory(store, clock: () => _now);
          final local = Podcast(
            feedUrl: FeedUrl(Uri.directory('/music/Show #1')),
            title: 'Local #1',
          );
          final file = Episode(
            audioUrl: AudioUrl(Uri.file('/music/Show #1/a#b.mp3')),
            guid: EpisodeId('/music/Show #1/a#b.mp3'),
            title: 'a',
          );
          await history.record(
            PodcastEpisode(local, file),
            position: const Duration(minutes: 1),
          );
          await history.record(
            PodcastEpisode(_podcast, _episode),
            position: const Duration(minutes: 1),
          );

          final seen = <EpisodeId?>[];
          final forgotten = await history.forgetWhere((key) {
            seen.add(key.id);
            return key.isIn(FolderUrl.ofShow(ShowFolder('/music')));
          });

          expect(forgotten, 1);
          // A "#" in a local path doesn't break the feed/guid split.
          expect(seen, contains('/music/Show #1/a#b.mp3'));
          expect(
            history.progressOf(PodcastEpisode(local, file)),
            isNull,
          );
          expect(
            history.progressOf(PodcastEpisode(_podcast, _episode)),
            isNotNull,
          );
          expect(
            store.entries.keys,
            [PodcastEpisode(_podcast, _episode).key],
          );
        },
      );

      test(
        'marks finished at the end, clears it when started again',
        () async {
          final history = ListeningHistory(
            InMemoryProgressStore(),
            clock: () => _now,
          );

          // Ended by the player.
          await history.record(
            PodcastEpisode(_podcast, _episode),
            completed: true,
            position: const Duration(minutes: 30),
          );
          expect(
            history.progressOf(PodcastEpisode(_podcast, _episode))?.isFinished,
            isTrue,
          );

          // Started again from 0: in progress again, ring back.
          await history.record(
            PodcastEpisode(_podcast, _episode),
            position: Duration.zero,
          );
          final restarted = history.progressOf(PodcastEpisode(_podcast, _episode));
          expect(restarted?.isFinished, isFalse);
          expect(restarted?.fraction, 0);

          // Paused in the last 10 s: counts as finished.
          await history.record(
            PodcastEpisode(_podcast, _episode),
            position: const Duration(minutes: 29, seconds: 55),
          );
          expect(
            history.progressOf(PodcastEpisode(_podcast, _episode))?.isFinished,
            isTrue,
          );
        },
      );

      test(
        'marking played puts the position at the best known end',
        () async {
          final history = ListeningHistory(
            InMemoryProgressStore(),
            clock: () => _now,
          );
          final noLength = Episode(
            audioUrl: AudioUrl(Uri.parse('https://example.com/2.mp3')),
            guid: EpisodeId('ep-2'),
            title: 'Episode 2',
          );
          final measured = Episode(
            audioUrl: AudioUrl(Uri.parse('https://example.com/3.mp3')),
            duration: const Duration(minutes: 30),
            guid: EpisodeId('ep-3'),
            title: 'Episode 3',
          );
          // The length that the player measured wins over the length of the feed.
          await history.record(
            PodcastEpisode(_podcast, measured),
            duration: const Duration(minutes: 31),
            position: const Duration(minutes: 1),
          );
          final episodes = [_episode, noLength, measured];
          void expectAtEnd() {
            expect(
              [
                for (final episode in episodes) history.progressOf(PodcastEpisode(_podcast, episode))?.position,
              ],
              [
                const Duration(minutes: 30),
                Duration.zero,
                const Duration(minutes: 31),
              ],
            );
            expect(
              history.finishedGuidsOf(_podcast),
              hasLength(3),
            );
          }

          for (final episode in episodes) {
            await history.markPlayed(PodcastEpisode(_podcast, episode));
          }
          expectAtEnd();

          await history.markAllUnplayed(episodes.map((e) => PodcastEpisode(_podcast, e)));
          await history.markAllPlayed(episodes.map((e) => PodcastEpisode(_podcast, e)));
          expectAtEnd();
        },
      );

      test(
        'defaults to 50 000 episodes',
        () {
          expect(
            ListeningHistory(InMemoryProgressStore()).maxEntries,
            50000,
          );
        },
      );

      test(
        'over a large limit, frees 1% at once',
        () async {
          final store = InMemoryProgressStore({
            for (var i = 0; i < 201; i++)
              EpisodeKey.stored('feed#k$i'): EpisodeProgress(
                position: const Duration(minutes: 1),
                updatedAt: _now.add(Duration(minutes: i)),
              ),
          });
          final history = ListeningHistory(store, maxEntries: 200);
          await history.load();
          // 201 > 200: down to 198 (limit minus 1%), the oldest gone.
          expect(history.length, 198);
          expect(
            store.entries.containsKey('feed#k0'),
            isFalse,
          );
          expect(
            store.entries.containsKey('feed#k200'),
            isTrue,
          );
        },
      );
    },
  );

  group(
    'DatabaseProgressStore',
    () {
      late AppDatabase db;
      setUp(() => db = AppDatabase(NativeDatabase.memory()));
      tearDown(() => db.close());

      test(
        'saves, loads and removes entries exactly',
        () async {
          final store = DatabaseProgressStore(db);
          const a = EpisodeKey.stored('feed#a');
          const b = EpisodeKey.stored('feed#b');
          final at = DateTime.utc(2026, 11, 25, 9, 30, 12, 345);
          final progress = EpisodeProgress(
            completed: true,
            duration: const Duration(minutes: 42),
            position: const Duration(milliseconds: 754321),
            updatedAt: at,
          );
          await store.save(a, progress);
          await store.save(b, _progress(60, durationSeconds: null));

          final loaded = await DatabaseProgressStore(db).loadAll();
          expect(loaded[a], progress); // Millisecond-exact, incl. the date.
          expect(loaded, contains(b));
          expect(loaded[b]?.duration, isNull);

          await store.removeAll({a});
          expect((await store.loadAll()).keys, [b]);
        },
      );

      test(
        'marking hundreds as played or unplayed: one notification, one '
        'write, kept',
        () async {
          final history = ListeningHistory(
            DatabaseProgressStore(db),
            clock: () => _now,
          );
          final many = [
            for (var i = 0; i < 500; i++)
              Episode(
                audioUrl: AudioUrl(Uri.parse('https://example.com/m$i.mp3')),
                duration: const Duration(minutes: 30),
                guid: EpisodeId('m$i'),
                title: 'Episode $i',
              ),
          ];
          await history.markPlayed(PodcastEpisode(_podcast, many.first));
          var notified = 0;
          history.addListener(() => notified++);

          await history.markAllPlayed(many.map((e) => PodcastEpisode(_podcast, e)));
          expect(notified, 1);
          final reloaded = ListeningHistory(DatabaseProgressStore(db));
          await reloaded.load();
          expect(
            reloaded.finishedGuidsOf(_podcast),
            hasLength(500),
          );

          await history.markAllUnplayed(many.take(10).map((e) => PodcastEpisode(_podcast, e)));
          expect(notified, 2);
          expect(
            history.finishedGuidsOf(_podcast),
            hasLength(490),
          );
          expect(
            history.progressOf(PodcastEpisode(_podcast, many.first))?.position,
            Duration.zero,
          );

          // Nothing to change: no notification.
          await history.markAllPlayed(many.skip(10).map((e) => PodcastEpisode(_podcast, e)));
          expect(notified, 2);
        },
      );

      test(
        'ListeningHistory works on top of it',
        () async {
          final history = ListeningHistory(
            DatabaseProgressStore(db),
            clock: () => _now,
          );
          await history.record(
            PodcastEpisode(_podcast, _episode),
            position: const Duration(minutes: 5),
          );
          final reloaded = ListeningHistory(DatabaseProgressStore(db));
          await reloaded.load();
          expect(
            reloaded.progressOf(PodcastEpisode(_podcast, _episode))?.position,
            const Duration(minutes: 5),
          );
        },
      );
    },
  );
}

EpisodeProgress _progress(
  int seconds, {
  bool completed = false,
  int? durationSeconds = 1800,
}) {
  return EpisodeProgress(
    completed: completed,
    duration: durationSeconds == null ? null : Duration(seconds: durationSeconds),
    position: Duration(seconds: seconds),
    updatedAt: _now,
  );
}
