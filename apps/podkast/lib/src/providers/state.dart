/// Providers that follow the plain Dart stores, also used outside the UI.
/// They expose values, so a widget rebuilds only when its value changes.
library;

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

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

part 'state.g.dart';

/// What the players show of Google Cast.
typedef CastState = ({
  bool isSupported,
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
});

/// The save to the device of [podcast] in progress, or null. A snapshot:
/// the job itself changes in place. [stopping]: Stop was tapped.
@riverpod
({int handled, bool stopping, int total, DateTime? waitingUntil})?
archiveProgress(Ref ref, Podcast podcast) {
  final archive = ref.watch(archiveProvider);
  _follow(ref, archive);
  return switch (archive.jobFor(podcast)) {
    final job? => (
      handled: job.handled,
      stopping: job.cancelled,
      total: job.total,
      waitingUntil: job.waitingUntil,
    ),
    null => null,
  };
}

/// How many times the image at [url] changed: what shows it watches this.
@riverpod
int artworkRevision(Ref ref, Uri url) {
  final artworks = ref.watch(artworksProvider);
  _follow(ref, artworks);
  return artworks.revisionOf(url);
}

@riverpod
CastState castState(Ref ref) {
  final caster = ref.watch(casterProvider);
  _follow(ref, caster);
  return (
    isSupported: caster.isSupported,
    targets: caster.targets,
    castingTo: caster.castingTo,
    isConnecting: caster.isConnecting,
    isPlaying: caster.isPlaying,
    position: caster.position,
    duration: caster.duration,
  );
}

/// The chapters of the episode in the player, in order; empty without.
@riverpod
List<Chapter> chapters(Ref ref) =>
    _value(ref, ref.watch(playerChaptersProvider).chapters);

/// The chapter that plays now, on the phone or on the Cast speaker.
@riverpod
Chapter? currentChapter(Ref ref) {
  final chapters = ref.watch(chaptersProvider);
  if (chapters.isEmpty) return null;
  final cast = ref.watch(castStateProvider);
  final position = cast.castingTo == null
      ? ref.watch(playbackPositionProvider)
      : cast.position;
  return chapterAt(chapters, position);
}

/// The speed and boost of the podcast in the player, or null.
@riverpod
PodcastSound? currentSound(Ref ref) {
  final playback = ref.watch(playbackProvider);
  _follow(ref, playback.sounds);
  return switch (ref.watch(nowPlayingProvider)) {
    final current? => playback.sounds.of(current.podcast.feedUrl),
    null => null,
  };
}

/// One episode's download, or null.
@riverpod
DownloadInfo? downloadInfo(Ref ref, PodcastEpisode item) {
  final downloads = ref.watch(downloadsProvider);
  _follow(ref, downloads);
  return downloads.infoFor(item);
}

/// Every download, most recent first, and the space used.
@riverpod
({List<DownloadInfo> all, int bytesOnDisk}) downloadList(Ref ref) {
  final downloads = ref.watch(downloadsProvider);
  _follow(ref, downloads);
  return (all: downloads.all, bytesOnDisk: downloads.totalBytesOnDisk);
}

/// Saved progress of one episode.
@riverpod
EpisodeProgress? episodeProgress(Ref ref, PodcastEpisode item) {
  final history = ref.watch(historyProvider);
  _follow(ref, history);
  return history.progressOf(item);
}

@riverpod
bool isSubscribed(Ref ref, Uri feedUrl) => ref
    .watch(subscribedPodcastsProvider)
    .any((podcast) => podcast.feedUrl == feedUrl);

/// The place of each podcast in the library, as the user ordered them.
@riverpod
Map<String, int> libraryPositions(Ref ref) {
  final store = ref.watch(libraryOrderProvider);
  _follow(ref, store);
  return store.positions;
}

@riverpod
LocalFolderState localFolder(Ref ref) {
  final library = ref.watch(localLibraryProvider);
  _follow(ref, library);
  return (
    folder: library.folder,
    access: library.access,
    shows: library.shows,
    isScanning: library.isScanning,
    folderMissing: library.folderMissing,
  );
}

/// The episode in the player, or null.
@riverpod
PodcastEpisode? nowPlaying(Ref ref) =>
    _value(ref, ref.watch(playbackProvider).nowPlaying);

/// Where playback is, updated several times a second.
@riverpod
Duration playbackPosition(Ref ref) =>
    _value(ref, ref.watch(playbackProvider).position);

@riverpod
PlaybackStatus playbackStatus(Ref ref) =>
    _value(ref, ref.watch(playbackProvider).status);

/// The played share of the episode, 0 to 1, on the phone or on the Cast
/// speaker. 0 while the length is not known.
@riverpod
double playedFraction(Ref ref) {
  final cast = ref.watch(castStateProvider);
  final casting = cast.castingTo != null;
  final length = casting
      ? cast.duration
      : ref.watch(playbackStatusProvider).duration;
  final total = length?.inMilliseconds ?? 0;
  if (total == 0) return 0;
  final at = casting ? cast.position : ref.watch(playbackPositionProvider);
  return (at.inMilliseconds / total).clamp(0.0, 1.0);
}

/// The user's Podcast Index key; null when not set.
@riverpod
PodcastIndexCredentials? podcastIndexCredentials(Ref ref) {
  final store = ref.watch(podcastIndexKeyProvider);
  _follow(ref, store);
  return store.credentials;
}

@riverpod
SleepTimerState? sleepTimer(Ref ref) =>
    _value(ref, ref.watch(playbackProvider).sleepTimer);

/// The subscriptions, sorted by title.
@riverpod
List<Podcast> subscribedPodcasts(Ref ref) {
  final subscriptions = ref.watch(subscriptionsProvider);
  _follow(ref, subscriptions);
  return subscriptions.podcasts;
}

/// The queue, in order.
@riverpod
List<PodcastEpisode> upNext(Ref ref) =>
    _value(ref, ref.watch(playbackProvider).upNext);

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

/// Episode lists hide the played episodes: one choice for every podcast,
/// kept across runs.
@Riverpod(keepAlive: true)
class HidePlayed extends _$HidePlayed {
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

/// The guids of the finished episodes of [podcast], live. Only a different set
/// notifies: the page must not rebuild every 5 s while playing.
@riverpod
class PlayedEpisodes extends _$PlayedEpisodes {
  @override
  Set<String> build(Podcast podcast) {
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
