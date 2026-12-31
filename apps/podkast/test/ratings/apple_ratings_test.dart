import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/ratings/apple_ratings.dart';
import 'package:shared_result/testing.dart';

import '../support/fakes.dart';

/// Two shows on one page, as Apple lists related podcasts too.
const _page =
    '<script>{"items":[{"productId":"99","ratingAverage":3.1,'
    '"totalNumberOfRatings":12,"formattedCount":"12"},'
    '{"productId":"1200361736","ratingAverage":4.6,'
    '"totalNumberOfRatings":534,"totalNumberOfReviews":0}]}</script>';

void main() {
  group(
    'parseAppleRating',
    () {
      test(
        'reads the rating of the requested show only',
        () {
          expect(
            parseAppleRating(_page, ItunesId(1200361736)),
            const AppleRating(average: 4.6, count: 534),
          );
          expect(
            parseAppleRating(_page, ItunesId(99)),
            const AppleRating(average: 3.1, count: 12),
          );
        },
      );

      test(
        'none when absent, or without ratings',
        () {
          expect(
            parseAppleRating(_page, ItunesId(5)),
            isNull,
          );
          expect(
            parseAppleRating('<html></html>', ItunesId(1)),
            isNull,
          );
          expect(
            parseAppleRating(
              '"productId":"1","ratingAverage":0,"totalNumberOfRatings":0',
              ItunesId(1),
            ),
            isNull,
          );
        },
      );
    },
  );

  test(
    'ApplePodcastsPage reads the French storefront page',
    () async {
      late Uri asked;
      final source = ApplePodcastsPage(
        httpClient: MockClient(
          (request) async {
            asked = request.url;
            return http.Response(_page, 200);
          },
        ),
      );
      expect(
        valueOf(await source.ratingFor(ItunesId(1200361736))),
        const AppleRating(average: 4.6, count: 534),
      );
      expect(
        asked.toString(),
        'https://podcasts.apple.com/fr/podcast/id1200361736',
      );
    },
  );

  test(
    'ApplePodcastsPage: no page is no rating, a refusal is a failure',
    () async {
      ApplePodcastsPage answering(int status) {
        return ApplePodcastsPage(
          httpClient: MockClient(
            (_) async => http.Response('', status),
          ),
        );
      }

      expect(
        valueOf(await answering(404).ratingFor(ItunesId(1))),
        isNull,
      );
      expect(
        failureOf(await answering(403).ratingFor(ItunesId(1))),
        isStatus(403),
      );
    },
  );

  group(
    'AppleRatings',
    () {
      late AppDatabase db;
      late FakeRatingSource source;
      late FakeItunesIdLookup lookup;
      var now = DateTime(2026, 11, 26);

      AppleRatings ratings() {
        return AppleRatings(
          clock: () => now,
          db: db,
          lookup: lookup,
          source: source,
        );
      }

      setUp(() {
        db = AppDatabase(NativeDatabase.memory());
        source = FakeRatingSource({
          ItunesId(1200361736): const AppleRating(average: 4.6, count: 534),
        });
        lookup = FakeItunesIdLookup(ItunesId(1200361736));
        now = DateTime(2026, 11, 26);
      });
      tearDown(() => db.close());

      final known = Podcast(
        feedUrl: FeedUrl(
          Uri.parse(
            'https://example.com/daily.xml',
          ),
        ),
        itunesId: ItunesId(1200361736),
        title: 'The Daily',
      );

      test(
        'fetched once, then cached for 3 days',
        () async {
          final r = ratings();
          expect(
            await r.ratingFor(known),
            source.ratings[ItunesId(1200361736)],
          );
          expect(
            await r.ratingFor(known),
            source.ratings[ItunesId(1200361736)],
          );
          expect(source.asked, [1200361736]);
          // Survives a restart (database).
          expect(
            await ratings().ratingFor(known),
            isNotNull,
          );
          expect(source.asked, hasLength(1));

          now = now.add(const Duration(days: 4));
          await r.ratingFor(known);
          expect(source.asked, hasLength(2));
          expect(lookup.asked, isEmpty);
        },
      );

      test(
        'looks up the Apple id of podcasts saved without one',
        () async {
          final saved = Podcast(
            feedUrl: FeedUrl(
              Uri.parse(
                'https://example.com/daily.xml',
              ),
            ),
            title: 'The Daily',
          );
          expect(
            await ratings().ratingFor(saved),
            isNotNull,
          );
          expect(lookup.asked, [saved]);
        },
      );

      test(
        'no rating is remembered too, without asking again',
        () async {
          lookup = FakeItunesIdLookup(null);
          final unknown = Podcast(
            feedUrl: FeedUrl(Uri.parse('https://x/f')),
            title: 'X',
          );
          expect(
            await ratings().ratingFor(unknown),
            isNull,
          );
          expect(
            await ratings().ratingFor(unknown),
            isNull,
          );
          expect(lookup.asked, hasLength(1));
          expect(source.asked, isEmpty);
        },
      );

      test(
        'offline: the last rating, even when old',
        () async {
          await ratings().ratingFor(known);
          now = now.add(const Duration(days: 10));
          source.fail = true;
          expect(
            await ratings().ratingFor(known),
            source.ratings[ItunesId(1200361736)],
          );
        },
      );

      test(
        'offline with nothing cached: none',
        () async {
          source.fail = true;
          expect(await ratings().ratingFor(known), isNull);
          expect(source.asked, [1200361736]);
        },
      );

      test(
        'local podcasts have none',
        () async {
          final local = Podcast(
            feedUrl: FeedUrl(Uri.file('/music/L')),
            title: 'L',
          );
          expect(await ratings().ratingFor(local), isNull);
          expect(lookup.asked, isEmpty);
        },
      );
    },
  );
}
