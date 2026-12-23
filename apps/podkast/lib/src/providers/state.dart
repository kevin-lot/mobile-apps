/// Providers that follow the plain Dart stores, also used outside the UI.
/// They expose values, so a widget rebuilds only when its value changes.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../cast/caster.dart';
import '../data/podcast_index_client.dart';
import '../data/rss_feed.dart';
import '../library/downloads.dart';
import '../local/local_library.dart';
import '../models/chapter.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import '../playback/listening_history.dart';
import '../playback/playback.dart';
import '../playback/podcast_sound.dart';
import '../playback/sleep_timer.dart';
import 'services.dart';

/// How many times the image at [url] changed: what shows it watches this.
final artworkRevisionProvider = Provider.autoDispose.family<int, Uri>((
  ref,
  url,
) {
  final artworks = ref.watch(artworksProvider);
  _follow(ref, artworks);
  return artworks.revisionOf(url);
});

final castStateProvider = Provider.autoDispose<CastState>((ref) {
  final caster = ref.watch(casterProvider);
  _follow(ref, caster);
  return (
    targets: caster.targets,
    castingTo: caster.castingTo,
    isConnecting: caster.isConnecting,
    isPlaying: caster.isPlaying,
    position: caster.position,
    duration: caster.duration,
  );
});

/// The chapters of the episode in the player, in order; empty without.
final chaptersProvider = Provider.autoDispose<List<Chapter>>(
  (ref) => _value(ref, ref.watch(playerChaptersProvider).chapters),
);

/// The chapter that plays now, on the phone or on the Cast speaker.
final currentChapterProvider = Provider.autoDispose<Chapter?>((ref) {
  final chapters = ref.watch(chaptersProvider);
  if (chapters.isEmpty) return null;
  final cast = ref.watch(castStateProvider);
  final position = cast.castingTo == null
      ? ref.watch(playbackPositionProvider)
      : cast.position;
  return chapterAt(chapters, position);
});

/// The speed and boost of the podcast in the player, or null.
final currentSoundProvider = Provider.autoDispose<PodcastSound?>((ref) {
  final playback = ref.watch(playbackProvider);
  _follow(ref, playback.sounds);
  return switch (ref.watch(nowPlayingProvider)) {
    final current? => playback.sounds.of(current.podcast.feedUrl),
    null => null,
  };
});

/// One episode's download, or null.
final downloadInfoProvider = Provider.autoDispose
    .family<DownloadInfo?, PodcastEpisode>((ref, item) {
      final downloads = ref.watch(downloadsProvider);
      _follow(ref, downloads);
      return downloads.infoFor(item);
    });

/// Every running or failed download, then every file of the folder, the
/// newest first; and the space that the files use.
final downloadListProvider =
    Provider.autoDispose<({List<DownloadInfo> all, int bytesOnDisk})>((ref) {
      final downloads = ref.watch(downloadsProvider);
      _follow(ref, downloads);
      return (all: downloads.all, bytesOnDisk: downloads.totalBytesOnDisk);
    });

/// Saved progress of one episode.
final episodeProgressProvider = Provider.autoDispose
    .family<EpisodeProgress?, PodcastEpisode>((ref, item) {
      final history = ref.watch(historyProvider);
      _follow(ref, history);
      return history.progressOf(item);
    });

/// Episode lists hide the played episodes: one choice for every podcast,
/// kept across runs.
final hidePlayedProvider = NotifierProvider<HidePlayed, bool>(HidePlayed.new);

final isSubscribedProvider = Provider.autoDispose.family<bool, Uri>(
  (ref, feedUrl) => ref
      .watch(subscribedPodcastsProvider)
      .any((podcast) => podcast.feedUrl == feedUrl),
);

/// The place of each podcast in the library, as the user ordered them.
final libraryPositionsProvider = Provider.autoDispose<Map<String, int>>((ref) {
  final store = ref.watch(libraryOrderProvider);
  _follow(ref, store);
  return store.positions;
});

final localFolderProvider = Provider.autoDispose<LocalFolderState>((ref) {
  final library = ref.watch(localLibraryProvider);
  _follow(ref, library);
  return (
    folder: library.folder,
    access: library.access,
    shows: library.shows,
    isScanning: library.isScanning,
    folderMissing: library.folderMissing,
    linkedFolders: library.linkedFolders,
  );
});

/// The episode in the player, or null.
final nowPlayingProvider = Provider.autoDispose<PodcastEpisode?>(
  (ref) => _value(ref, ref.watch(playbackProvider).nowPlaying),
);

/// Where playback is, updated several times a second.
final playbackPositionProvider = Provider.autoDispose<Duration>(
  (ref) => _value(ref, ref.watch(playbackProvider).position),
);

final playbackStatusProvider = Provider.autoDispose<PlaybackStatus>(
  (ref) => _value(ref, ref.watch(playbackProvider).status),
);

/// The guids of the finished episodes of a podcast, live: see [PlayedEpisodes].
final playedEpisodesProvider = NotifierProvider.autoDispose
    .family<PlayedEpisodes, Set<String>, Podcast>(PlayedEpisodes.new);

/// The played share of the episode, 0 to 1, on the phone or on the Cast
/// speaker. 0 while the length is not known.
final playedFractionProvider = Provider.autoDispose<double>((ref) {
  final cast = ref.watch(castStateProvider);
  final casting = cast.castingTo != null;
  final length = casting
      ? cast.duration
      : ref.watch(playbackStatusProvider).duration;
  final total = length?.inMilliseconds ?? 0;
  if (total == 0) return 0;
  final at = casting ? cast.position : ref.watch(playbackPositionProvider);
  return (at.inMilliseconds / total).clamp(0.0, 1.0);
});

/// The user's Podcast Index key; null when not set.
final podcastIndexCredentialsProvider =
    Provider.autoDispose<PodcastIndexCredentials?>((ref) {
      final store = ref.watch(podcastIndexKeyProvider);
      _follow(ref, store);
      return store.credentials;
    });

final sleepTimerProvider = Provider.autoDispose<SleepTimerState?>(
  (ref) => _value(ref, ref.watch(playbackProvider).sleepTimer),
);

/// The subscriptions, sorted by title.
final subscribedPodcastsProvider = Provider.autoDispose<List<Podcast>>((ref) {
  final subscriptions = ref.watch(subscriptionsProvider);
  _follow(ref, subscriptions);
  return subscriptions.podcasts;
});

/// The queue, in order.
final upNextProvider = Provider.autoDispose<List<PodcastEpisode>>(
  (ref) => _value(ref, ref.watch(playbackProvider).upNext),
);

/// What the players show of Google Cast.
typedef CastState = ({
  List<CastTarget> targets,
  CastTarget? castingTo,
  bool isConnecting,
  bool isPlaying,
  Duration position,
  Duration? duration,
});

/// What the podcast list and the settings show of the folder.
typedef LocalFolderState = ({
  String? folder,
  LocalAccess access,
  List<PodcastFeed>? shows,
  bool isScanning,
  bool folderMissing,
  Map<Uri, Uri> linkedFolders,
});

/// Recomputes the provider whenever [source] notifies, and stops following
/// it when the provider is disposed.
void _follow(Ref ref, Listenable source) {
  void changed() => ref.invalidateSelf();
  source.addListener(changed);
  ref.onDispose(() => source.removeListener(changed));
}

T _value<T>(Ref ref, ValueListenable<T> source) {
  _follow(ref, source);
  return source.value;
}

/// The choice of [hidePlayedProvider].
class HidePlayed extends Notifier<bool> {
  static const _key = 'episodes.hidePlayed';

  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> toggle() async {
    state = !state;
    await ref.read(settingsProvider).setBool(_key, state);
  }

  Future<void> _load() async {
    final saved = await ref.read(settingsProvider).getBool(_key);
    if (saved != null && ref.mounted) state = saved;
  }
}

/// Only a different set notifies: the page of [podcast] must not rebuild every
/// 5 s while playing.
class PlayedEpisodes extends Notifier<Set<String>> {
  PlayedEpisodes(this.podcast);

  final Podcast podcast;

  @override
  Set<String> build() {
    final history = ref.watch(historyProvider);
    _follow(ref, history);
    return history.finishedGuidsOf(podcast);
  }

  @override
  bool updateShouldNotify(Set<String> previous, Set<String> next) =>
      !setEquals(previous, next);
}

extension CastControl on CastState {
  /// Play and pause go to the Cast speaker: casting, or connecting to it.
  bool get onSpeaker => castingTo != null || isConnecting;
}
