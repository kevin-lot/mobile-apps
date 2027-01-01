/// The podcasts and the episodes of the tips: they are in no library.
library;

import '../../models/addresses.dart';
import '../../models/episode.dart';
import '../../models/ids.dart';
import '../../models/podcast.dart';
import '../../models/podcast_episode.dart';
import '../texts.dart';

/// The words of the samples, in the language of the app.
extension TipSamples on PodkastTexts {
  /// Episodes of one podcast, the last one first.
  List<PodcastEpisode> get sampleEpisodes {
    return [
      for (var number = 48; number > 43; number--)
        _episode(
          sampleSpace,
          minutes: 272 - 5 * number,
          title: sampleEpisode(number: number),
        ),
    ];
  }

  /// The titles of six podcasts.
  List<String> get samplePodcasts {
    return [sampleSpace, sampleVolcanoes, sampleBees, sampleMiddleAges, sampleMarket, 'Jazz'];
  }

  /// One episode for each podcast.
  List<PodcastEpisode> get sampleQueue {
    return [
      for (final (place, podcast) in samplePodcasts.indexed)
        _episode(
          podcast,
          minutes: 30 + 4 * place,
          title: sampleEpisode(number: 12 + 7 * place),
        ),
    ];
  }

  PodcastEpisode _episode(
    String podcast, {
    required int minutes,
    required String title,
  }) {
    // `.invalid` is no real address.
    final address = Uri.https('tips.invalid', '$podcast/$title');
    return PodcastEpisode(
      Podcast(
        feedUrl: FeedUrl(Uri.https('tips.invalid', podcast)),
        title: podcast,
      ),
      Episode(
        audioUrl: AudioUrl(address),
        duration: Duration(minutes: minutes),
        guid: EpisodeId('$address'),
        title: title,
      ),
    );
  }
}
