import 'package:shared_result/result.dart';

import '../data/podcast_index_client.dart';
import '../models/addresses.dart';
import '../models/podcast.dart';

/// The requests to the directory at the same time.
const _together = 6;

/// The podcasts that a link can have, and the others. The address of a private
/// or paid podcast often has the code of its listener.
class ShareablePodcasts {
  const ShareablePodcasts({
    required this.private,
    required this.public,
  });

  /// Also those that the directory could not check.
  final List<Podcast> private;

  final List<Podcast> public;

  /// Sorts [podcasts], in their order: a directory lists only public ones.
  static Future<ShareablePodcasts> of(
    List<Podcast> podcasts,
    FeedLookup directory,
  ) async {
    final public = <FeedUrl>{};
    final unknown = <FeedUrl>[];
    for (final Podcast(:feedUrl, :id, :itunesId) in podcasts) {
      // A name and a password in the address: no directory must see them.
      if (feedUrl.value.userInfo.isNotEmpty) continue;
      if (id != null || itunesId != null) {
        public.add(feedUrl);
        continue;
      }
      unknown.add(feedUrl);
    }
    for (var i = 0; i < unknown.length; i += _together) {
      await Future.wait([
        for (final feed in unknown.skip(i).take(_together))
          directory.lists(feed).then((listed) {
            if (listed case Ok(value: true)) public.add(feed);
          }),
      ]);
    }
    return ShareablePodcasts(
      private: [
        for (final podcast in podcasts)
          if (!public.contains(podcast.feedUrl)) podcast,
      ],
      public: [
        for (final podcast in podcasts)
          if (public.contains(podcast.feedUrl)) podcast,
      ],
    );
  }
}
