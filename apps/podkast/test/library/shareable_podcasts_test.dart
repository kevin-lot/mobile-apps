import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/library/shareable_podcasts.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';

import '../support/fakes.dart';

void main() {
  test(
    'a podcast of a directory is public, with no request',
    () async {
      final apple = _podcast('a', itunesId: ItunesId(1));
      final index = _podcast('b', id: PodcastIndexId(2));
      final lookup = FakeFeedLookup();

      final sorted = await ShareablePodcasts.of([apple, index], lookup);

      expect(sorted.public, [apple, index]);
      expect(sorted.private, isEmpty);
      expect(lookup.asked, isEmpty);
    },
  );

  test(
    'the others: public only when Podcast Index lists them',
    () async {
      final podcasts = [for (var i = 0; i < 20; i++) _podcast('$i')];
      final listed = {podcasts[0].feedUrl, podcasts[19].feedUrl};
      final lookup = FakeFeedLookup(
        listed: listed,
        notChecked: {podcasts[1].feedUrl},
      );

      final sorted = await ShareablePodcasts.of(podcasts, lookup);

      expect(
        sorted.public,
        [podcasts[0], podcasts[19]],
      );
      expect(sorted.private, podcasts.sublist(1, 19));
      expect(lookup.asked, hasLength(20));
    },
  );

  test(
    'a password in the address: private, and no directory sees it',
    () async {
      final paid = Podcast(
        feedUrl: FeedUrl(
          Uri.parse(
            'https://me:secret@example.com/feed',
          ),
        ),
        itunesId: ItunesId(3),
        title: 'Paid',
      );
      final lookup = FakeFeedLookup(listed: {paid.feedUrl});

      final sorted = await ShareablePodcasts.of([paid], lookup);

      expect(sorted.private, [paid]);
      expect(lookup.asked, isEmpty);
    },
  );
}

Podcast _podcast(
  String name, {
  PodcastIndexId? id,
  ItunesId? itunesId,
}) {
  return Podcast(
    feedUrl: FeedUrl(Uri.parse('https://example.com/$name')),
    id: id,
    itunesId: itunesId,
    title: name,
  );
}
