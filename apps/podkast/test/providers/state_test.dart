import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/subscriptions.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/providers/services.dart';
import 'package:podkast/src/providers/state.dart';
import 'package:shared_app/providers.dart';

import '../support/fakes.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late FakePlayback playback;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    playback = FakePlayback();
    container = ProviderContainer(
      overrides: [
        playbackProvider.overrideWithValue(playback),
        subscriptionsProvider.overrideWithValue(SubscriptionStore(db)),
      ],
      retry: noRetry,
    );
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test(
    'one episode\'s progress notifies only when it changes',
    () async {
      final seen = <String>[];
      container.listen(
        episodeProgressProvider(
          PodcastEpisode(
            dartPodcast,
            nullSafetyEpisode,
          ),
        ),
        (_, next) => seen.add('a ${next?.position.inMinutes}'),
      );
      container.listen(
        episodeProgressProvider(
          PodcastEpisode(
            dartPodcast,
            olderEpisode,
          ),
        ),
        (_, next) => seen.add('b ${next?.position.inMinutes}'),
      );

      await playback.history.record(
        PodcastEpisode(dartPodcast, nullSafetyEpisode),
        position: const Duration(minutes: 3),
      );
      await container.pump();
      // Only the episode that moved: the other one's value is the same.
      expect(seen, ['a 3']);
    },
  );

  test(
    'the played set notifies only when it changes',
    () async {
      var notified = 0;
      container.listen(
        playedEpisodesProvider(dartPodcast),
        (_, _) => notified++,
      );

      // Playing moves a position: same played set, no rebuild of the page.
      await playback.history.record(
        PodcastEpisode(dartPodcast, nullSafetyEpisode),
        position: const Duration(minutes: 3),
      );
      await container.pump();
      expect(notified, 0);

      await playback.history.markPlayed(
        PodcastEpisode(
          dartPodcast,
          olderEpisode,
        ),
      );
      await container.pump();
      expect(notified, 1);
      expect(
        container.read(playedEpisodesProvider(dartPodcast)),
        {
          olderEpisode.guid,
        },
      );
    },
  );

  test(
    'subscribed or not follows the store',
    () async {
      final url = dartPodcast.feedUrl;
      expect(
        container.read(isSubscribedProvider(url)),
        isFalse,
      );
      container.listen(isSubscribedProvider(url), (_, _) {});
      await container.read(subscriptionsProvider).subscribe(dartPodcast);
      await container.pump();
      expect(
        container.read(isSubscribedProvider(url)),
        isTrue,
      );
    },
  );

  test(
    'the player state follows the player',
    () async {
      container.listen(nowPlayingProvider, (_, _) {});
      expect(
        container.read(nowPlayingProvider),
        isNull,
      );
      await playback.playEpisode(
        PodcastEpisode(
          dartPodcast,
          nullSafetyEpisode,
        ),
      );
      await container.pump();
      expect(
        container.read(nowPlayingProvider)?.episode,
        nullSafetyEpisode,
      );
    },
  );
}
