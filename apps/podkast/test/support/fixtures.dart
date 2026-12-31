/// Podcasts and episodes the tests share, and matchers for feeds.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart' show isA;
import 'package:flutter_test/flutter_test.dart' show Matcher;
import 'package:flutter_test/flutter_test.dart' show predicate;
import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:shared_http/http_client.dart';

/// The failure of a phone without network.
const offlineFailure = AnswerNotRead(NoAnswer('offline'));

final dartPodcast = Podcast(
  author: 'Bob',
  feedUrl: FeedUrl(
    Uri.parse(
      'https://example.com/dart.xml',
    ),
  ),
  title: 'Dart Weekly',
);

/// Local show used by the On device tab tests.
final localShow = localShowIn('/music/Podcasts');

final nullSafetyEpisode = Episode(
  audioUrl: AudioUrl(Uri.parse('https://example.com/1.mp3')),
  duration: const Duration(minutes: 42),
  guid: EpisodeId('1'),
  publishedAt: DateTime.utc(2026, 11, 20, 12),
  title: 'Null safety deep dive',
);

final olderEpisode = Episode(
  audioUrl: AudioUrl(Uri.parse('https://example.com/0.mp3')),
  duration: const Duration(minutes: 38),
  guid: EpisodeId('0'),
  publishedAt: DateTime.utc(2026, 11, 13, 12),
  title: 'Records and patterns',
);

final trendingPodcast = Podcast(
  author: 'Alice',
  feedUrl: FeedUrl(
    Uri.parse(
      'https://example.com/trending.xml',
    ),
  ),
  title: 'Trending Show',
);

/// A [BadStatus] with [statusCode].
Matcher isStatus(int statusCode) {
  return isA<BadStatus>().having(
    (failure) => failure.statusCode.value,
    'statusCode',
    statusCode,
  );
}

/// [localShow], as found in [folder].
PodcastFeed localShowIn(String folder) {
  final dir = '$folder/Archive Talk';
  return PodcastFeed(
    episodes: [
      Episode(
        audioUrl: AudioUrl(Uri.file('$dir/ep2.mp3')),
        duration: const Duration(minutes: 55),
        guid: EpisodeId('$dir/ep2.mp3'),
        title: 'Old episode 2',
      ),
    ],
    podcast: Podcast(
      author: 'Jane Doe',
      feedUrl: FeedUrl(Uri.directory(dir)),
      title: 'Archive Talk',
    ),
  );
}

/// A feed with the same podcast and episodes (feeds have no `==`).
Matcher sameFeed(PodcastFeed expected) {
  return predicate<PodcastFeed?>(
    (feed) => feed != null && feed.podcast == expected.podcast && listEquals(feed.episodes, expected.episodes),
    'the feed of ${expected.podcast.title}',
  );
}

Matcher sameFeeds(List<PodcastFeed> expected) {
  return predicate<List<PodcastFeed>?>(
    (feeds) =>
        feeds != null &&
        feeds.length == expected.length &&
        [
          for (final (i, feed) in feeds.indexed) sameFeed(expected[i]).matches(feed, {}),
        ].every((same) => same),
    'the feeds of ${[for (final f in expected) f.podcast.title]}',
  );
}
