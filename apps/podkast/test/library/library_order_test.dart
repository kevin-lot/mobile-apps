import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/library_order.dart';
import 'package:podkast/src/library/subscriptions.dart';
import 'package:podkast/src/local/local_show_store.dart';
import 'package:podkast/src/local/scanned_show.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/models/category.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';

final _alpha = _podcast('Alpha');
final _beta = _podcast('Beta');
final _gamma = _podcast('Gamma');

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late LibraryOrderStore order;
  late SubscriptionStore subscriptions;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    order = LibraryOrderStore(db);
    await order.load();
    subscriptions = SubscriptionStore(db);
    await subscriptions.load();
  });
  tearDown(() async {
    order.dispose();
    subscriptions.dispose();
    await db.close();
  });

  /// The positions once the database has told the store.
  Future<List<Podcast>> sorted(List<Podcast> podcasts) async {
    await pumpEventQueue();
    return inLibraryOrder(podcasts, order.positions);
  }

  test(
    'the places first, then the podcasts without a place, by title',
    () {
      final positions = {_gamma.feedUrl: 0};
      expect(
        inLibraryOrder([_beta, _gamma, _alpha], positions),
        [
          _gamma,
          _alpha,
          _beta,
        ],
      );
    },
  );

  test(
    'a new subscription goes at the end, not at its title',
    () async {
      await subscriptions.subscribe(_gamma);
      await subscriptions.subscribe(_alpha);

      expect(
        await sorted([_alpha, _gamma]),
        [_gamma, _alpha],
      );
    },
  );

  test(
    'a move keeps the others in order, and the next start reads it',
    () async {
      for (final podcast in [_alpha, _beta, _gamma]) {
        await subscriptions.subscribe(podcast);
      }
      await pumpEventQueue();

      await order.movePodcast(
        _gamma.feedUrl,
        before: _alpha.feedUrl,
        category: null,
      );
      expect(
        inLibraryOrder([_alpha, _beta, _gamma], order.positions),
        [
          _gamma,
          _alpha,
          _beta,
        ],
      );

      final next = LibraryOrderStore(db);
      await next.load();
      addTearDown(next.dispose);
      expect(
        inLibraryOrder([_alpha, _beta, _gamma], next.positions),
        [
          _gamma,
          _alpha,
          _beta,
        ],
      );
    },
  );

  test(
    'a move keeps the places of the podcasts not shown',
    () async {
      for (final podcast in [_alpha, _beta, _gamma]) {
        await subscriptions.subscribe(podcast);
      }
      await pumpEventQueue();

      // Beta is not shown: its folder is gone, for example.
      await order.movePodcast(
        _gamma.feedUrl,
        before: _alpha.feedUrl,
        category: null,
      );

      expect(
        inLibraryOrder([_alpha, _beta, _gamma], order.positions),
        [
          _gamma,
          _alpha,
          _beta,
        ],
      );
    },
  );

  test(
    'a podcast that comes back after an unsubscribe goes at the end',
    () async {
      for (final podcast in [_alpha, _beta, _gamma]) {
        await subscriptions.subscribe(podcast);
      }
      await subscriptions.unsubscribe(_alpha.feedUrl);
      await subscriptions.subscribe(_alpha);

      expect(
        await sorted([_alpha, _beta, _gamma]),
        [_beta, _gamma, _alpha],
      );
    },
  );

  test(
    'a move just after a subscribe keeps the new place, at the end',
    () async {
      for (final podcast in [_alpha, _beta]) {
        await subscriptions.subscribe(podcast);
      }
      await pumpEventQueue();

      // The store has not read the place of Gamma yet.
      await subscriptions.subscribe(_gamma);
      await order.movePodcast(
        _beta.feedUrl,
        before: _alpha.feedUrl,
        category: null,
      );

      expect(
        await sorted([_alpha, _beta, _gamma]),
        [_beta, _alpha, _gamma],
      );
      final next = LibraryOrderStore(db);
      await next.load();
      addTearDown(next.dispose);
      expect(next.positions[_gamma.feedUrl], 2);
    },
  );

  group(
    'the categories',
    () {
      final news = CategoryName('News');
      final science = CategoryName('Science');

      String titleOf(FeedUrl url) {
        return [
          _alpha,
          _beta,
          _gamma,
        ].firstWhere((podcast) => podcast.feedUrl == url).title;
      }

      /// The titles in each category, as the next start reads them.
      Future<List<String>> stored() async {
        final next = LibraryOrderStore(db);
        await next.load();
        addTearDown(next.dispose);
        expect(next.sections, order.sections);
        return [
          for (final LibrarySection(:category, :podcasts) in next.sections)
            '${category?.name.value}: ${podcasts.map(titleOf).join(', ')}',
        ];
      }

      setUp(() async {
        for (final podcast in [_alpha, _beta, _gamma]) {
          await subscriptions.subscribe(podcast);
        }
        await pumpEventQueue();
      });

      test(
        'a new one goes before the podcasts with no category',
        () async {
          await order.addCategory(news, _beta.feedUrl);

          expect(
            await stored(),
            ['News: Beta', 'null: Alpha, Gamma'],
          );
          // The lists of the app follow the screen.
          expect(
            await sorted([_alpha, _beta, _gamma]),
            [_beta, _alpha, _gamma],
          );
        },
      );

      test(
        'a podcast goes in a category, before another, then out',
        () async {
          final id = await order.addCategory(news, _beta.feedUrl);
          await order.movePodcast(
            _gamma.feedUrl,
            before: null,
            category: id,
          );
          await order.movePodcast(
            _alpha.feedUrl,
            before: _gamma.feedUrl,
            category: id,
          );
          expect(
            await stored(),
            ['News: Beta, Alpha, Gamma'],
          );

          await order.movePodcast(
            _beta.feedUrl,
            before: null,
            category: null,
          );
          expect(
            await stored(),
            ['News: Alpha, Gamma', 'null: Beta'],
          );
        },
      );

      test(
        'they change places and names',
        () async {
          final first = await order.addCategory(news, _beta.feedUrl);
          final second = await order.addCategory(science, _gamma.feedUrl);
          await order.moveCategory(second, before: first);
          await order.renameCategory(first, CategoryName(' World '));
          expect(
            await stored(),
            ['Science: Gamma', 'World: Beta', 'null: Alpha'],
          );

          await order.moveCategory(second, before: null);
          expect(
            (await stored()).map((section) => section.split(':').first),
            [
              'World',
              'Science',
              'null',
            ],
          );
        },
      );

      test(
        'one with no podcast left goes away',
        () async {
          final id = await order.addCategory(news, _beta.feedUrl);
          await order.movePodcast(
            _beta.feedUrl,
            before: null,
            category: null,
          );
          expect(
            (await stored()).map((section) => section.split(':').first),
            [
              'null',
            ],
          );
          expect(
            await db.select(db.categories).get(),
            isEmpty,
          );

          // A late move to it: the podcast stays in the library.
          await order.movePodcast(
            _beta.feedUrl,
            before: null,
            category: id,
          );
          expect(
            await stored(),
            ['null: Alpha, Gamma, Beta'],
          );

          await order.addCategory(news, _beta.feedUrl);
          await subscriptions.unsubscribe(_beta.feedUrl);
          await pumpEventQueue();
          expect(
            (await stored()).map((section) => section.split(':').first),
            [
              'null',
            ],
          );
          expect(
            await db.select(db.categories).get(),
            isEmpty,
          );
        },
      );

      test(
        'a removed one leaves its podcasts, with no category',
        () async {
          final id = await order.addCategory(news, _beta.feedUrl);
          await order.deleteCategory(id);
          expect(
            await stored(),
            ['null: Beta, Alpha, Gamma'],
          );
        },
      );

      test(
        'changes one after the other, with no wait: all stay',
        () async {
          final adding = order.addCategory(news, _beta.feedUrl);
          final other = order.addCategory(science, _gamma.feedUrl);
          final [added, otherAdded] = await Future.wait([adding, other]);
          expect(added, isNot(otherAdded));
          expect(
            await stored(),
            ['News: Beta', 'Science: Gamma', 'null: Alpha'],
          );
        },
      );
    },
  );

  test(
    'a new show of the folder goes at the end',
    () async {
      await subscriptions.subscribe(_gamma);
      final folderShow = Podcast(
        feedUrl: FeedUrl(Uri.directory('/podcasts/Aaa')),
        title: 'Aaa',
      );
      await LocalShowStore(db).store(
        ScannedShow(
          files: [
            ScannedFile(
              episode: Episode(
                audioUrl: AudioUrl(Uri.file('/podcasts/Aaa/1.mp3')),
                guid: EpisodeId('/podcasts/Aaa/1.mp3'),
                title: 'One',
              ),
              modified: DateTime(2026),
              sizeInBytes: ByteSize(1),
            ),
          ],
          filesRead: 1,
          podcast: folderShow,
        ),
      );

      expect(
        await sorted([folderShow, _gamma]),
        [_gamma, folderShow],
      );
    },
  );
}

Podcast _podcast(String title) {
  return Podcast(
    feedUrl: FeedUrl(
      Uri.parse(
        'https://example.com/${title.toLowerCase()}.xml',
      ),
    ),
    title: title,
  );
}
