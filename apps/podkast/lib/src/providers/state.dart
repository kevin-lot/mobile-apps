/// Providers that follow the plain Dart stores, also used outside the UI.
/// They expose values, so a widget rebuilds only when its value changes.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_app/providers.dart';

import 'package:shared_storage/settings.dart';

import '../cast/caster.dart';
import '../data/podcast_index_credentials.dart';
import '../data/rss_feed.dart';
import '../library/downloads.dart';
import '../library/library_order.dart';
import '../local/local_library.dart';
import '../models/addresses.dart';
import '../models/byte_size.dart';
import '../models/chapter.dart';
import '../models/ids.dart';
import '../models/paths.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import '../playback/episode_player.dart';
import '../playback/listening_history.dart';
import '../playback/playback.dart';
import '../playback/podcast_sound.dart';
import '../playback/sleep_timer.dart';
import 'services.dart';

/// The Cast speakers, and the one that plays.
extension type const CastState._(
  ({CastTarget? castingTo, bool isConnecting, List<CastTarget> targets}) _value,
) {
  const CastState({
    required CastTarget? castingTo,
    required bool isConnecting,
    required List<CastTarget> targets,
  }) : this._((
         castingTo: castingTo,
         isConnecting: isConnecting,
         targets: targets,
       ));

  CastTarget? get castingTo => _value.castingTo;

  bool get isConnecting => _value.isConnecting;

  List<CastTarget> get targets => _value.targets;
}

/// The downloads, and the space that the files use.
extension type const DownloadList._(
  ({List<DownloadInfo> all, ByteSize bytesOnDisk}) _value,
) {
  const DownloadList({
    required List<DownloadInfo> all,
    required ByteSize bytesOnDisk,
  }) : this._((all: all, bytesOnDisk: bytesOnDisk));

  List<DownloadInfo> get all => _value.all;

  ByteSize get bytesOnDisk => _value.bytesOnDisk;
}

/// What the podcast list and the settings show of the folder.
extension type const LocalFolderState._(
  ({
    LocalAccess access,
    RootFolder? folder,
    bool folderMissing,
    bool isScanning,
    Map<FeedUrl, FolderUrl> linkedFolders,
    List<PodcastFeed>? shows,
  })
  _value,
) {
  const LocalFolderState({
    required LocalAccess access,
    required RootFolder? folder,
    required bool folderMissing,
    required bool isScanning,
    required Map<FeedUrl, FolderUrl> linkedFolders,
    required List<PodcastFeed>? shows,
  }) : this._((
         access: access,
         folder: folder,
         folderMissing: folderMissing,
         isScanning: isScanning,
         linkedFolders: linkedFolders,
         shows: shows,
       ));

  LocalAccess get access => _value.access;

  RootFolder? get folder => _value.folder;

  bool get folderMissing => _value.folderMissing;

  bool get isScanning => _value.isScanning;

  Map<FeedUrl, FolderUrl> get linkedFolders => _value.linkedFolders;

  List<PodcastFeed>? get shows => _value.shows;
}

/// How many times the image at [url] changed: what shows it watches this.
final artworkRevisionProvider = Provider.autoDispose.family<int, ArtworkUrl>((
  ref,
  url,
) {
  final artworks = ref.watch(artworksProvider);
  follow(ref, artworks);
  return artworks.revisionOf(url);
});

final castStateProvider = Provider.autoDispose<CastState>((ref) {
  final caster = ref.watch(casterProvider);
  follow(ref, caster);
  return CastState(
    castingTo: caster.castingTo,
    isConnecting: caster.isConnecting,
    targets: caster.targets,
  );
});

/// How many lines of podcasts a category has in the library.
final categoryLinesProvider =
    NotifierProvider<CategoryLinesChoice, CategoryLines>(
      CategoryLinesChoice.new,
    );

/// The chapters of the episode in the player, in order; empty without.
final chaptersProvider = Provider.autoDispose<List<Chapter>>(
  (ref) => _value(ref, ref.watch(playerChaptersProvider).chapters),
);

/// The chapter that plays now, on the phone or on the Cast speaker.
final currentChapterProvider = Provider.autoDispose<Chapter?>((ref) {
  final chapters = ref.watch(chaptersProvider);
  if (chapters.isEmpty) return null;
  return chapterAt(
    chapters,
    ref.watch(playStateProvider.select((state) => state.position)),
  );
});

/// The speed and boost of the podcast in the player, or null.
final currentSoundProvider = Provider.autoDispose<PodcastSound?>((ref) {
  final playback = ref.watch(playbackProvider);
  follow(ref, playback.sounds);
  return switch (ref.watch(nowPlayingProvider)) {
    final current? => playback.sounds.of(current.podcast.feedUrl),
    null => null,
  };
});

/// One episode's download, or null.
final downloadInfoProvider = Provider.autoDispose
    .family<DownloadInfo?, PodcastEpisode>((ref, item) {
      final downloads = ref.watch(downloadsProvider);
      follow(ref, downloads);
      return downloads.infoFor(item);
    });

/// Every running or failed download, then every file of the folder, the
/// newest first; and the space that the files use.
final downloadListProvider = Provider.autoDispose<DownloadList>((ref) {
  final downloads = ref.watch(downloadsProvider);
  follow(ref, downloads);
  return DownloadList(
    all: downloads.all,
    bytesOnDisk: downloads.totalBytesOnDisk,
  );
});

/// Saved progress of one episode.
final episodeProgressProvider = Provider.autoDispose
    .family<EpisodeProgress?, PodcastEpisode>((ref, item) {
      final history = ref.watch(historyProvider);
      follow(ref, history);
      return history.progressOf(item);
    });

/// Episode lists hide the played episodes: one choice for every podcast,
/// kept across runs.
final hidePlayedProvider = NotifierProvider<HidePlayed, bool>(HidePlayed.new);

final isSubscribedProvider = Provider.autoDispose.family<bool, FeedUrl>(
  (ref, feedUrl) => ref
      .watch(subscribedPodcastsProvider)
      .any((podcast) => podcast.feedUrl == feedUrl),
);

/// The categories of the library with their podcasts, as the user ordered them.
final libraryOrderSectionsProvider = Provider.autoDispose<List<LibrarySection>>(
  (ref) {
    final store = ref.watch(libraryOrderProvider);
    follow(ref, store);
    return store.sections;
  },
);

/// The place of each podcast in the library, as the user ordered them.
final libraryPositionsProvider = Provider.autoDispose<Map<FeedUrl, int>>((ref) {
  final store = ref.watch(libraryOrderProvider);
  follow(ref, store);
  return store.positions;
});

final localFolderProvider = Provider.autoDispose<LocalFolderState>((ref) {
  final library = ref.watch(localLibraryProvider);
  follow(ref, library);
  return LocalFolderState(
    access: library.access,
    folder: library.folder,
    folderMissing: library.folderMissing,
    isScanning: library.isScanning,
    linkedFolders: library.linkedFolders,
    shows: library.shows,
  );
});

/// The episode in the player, or null.
final nowPlayingProvider = Provider.autoDispose<PodcastEpisode?>(
  (ref) => _value(ref, ref.watch(playbackProvider).nowPlaying),
);

final playbackStatusProvider = Provider.autoDispose<PlaybackStatus>(
  (ref) => _value(ref, ref.watch(playbackProvider).status),
);

/// The guids of the finished episodes of a podcast, live: see [PlayedEpisodes].
final playedEpisodesProvider = NotifierProvider.autoDispose
    .family<PlayedEpisodes, Set<EpisodeId>, Podcast>(PlayedEpisodes.new);

/// What the players show of the episode, on the phone or on the Cast speaker:
/// updated several times a second.
final playStateProvider = Provider.autoDispose<PlayState>((ref) {
  final player = ref.watch(episodePlayerProvider);
  follow(ref, player.changes);
  return player.state;
});

/// The user's Podcast Index key; null when not set.
final podcastIndexCredentialsProvider =
    Provider.autoDispose<PodcastIndexCredentials?>((ref) {
      final store = ref.watch(podcastIndexKeyProvider);
      follow(ref, store);
      return store.credentials;
    });

/// The time left of the sleep timer, in whole seconds: it goes on with the
/// position of the episode.
final sleepTimeLeftProvider = Provider.autoDispose<Duration?>((ref) {
  final timer = ref.watch(sleepTimerProvider);
  follow(ref, timer);
  follow(ref, ref.watch(episodePlayerProvider).changes);
  final left = timer.timeLeft;
  return left == null ? null : Duration(seconds: left.inSeconds);
});

/// The running sleep timer, if any.
final sleepTimerStateProvider = Provider.autoDispose<SleepTimerState?>(
  (ref) => _value(ref, ref.watch(sleepTimerProvider)),
);

/// The subscriptions, sorted by title.
final subscribedPodcastsProvider = Provider.autoDispose<List<Podcast>>((ref) {
  final subscriptions = ref.watch(subscriptionsProvider);
  follow(ref, subscriptions);
  return subscriptions.podcasts;
});

/// The queue, in order.
final upNextProvider = Provider.autoDispose<List<PodcastEpisode>>(
  (ref) => _value(ref, ref.watch(playbackProvider).upNext),
);

/// The lines of a category that does not fit on one line. They scroll together.
enum CategoryLines {
  one(1),
  two(2);

  const CategoryLines(this.count);

  final int count;
}

/// The choice of [categoryLinesProvider], kept across runs.
class CategoryLinesChoice extends Notifier<CategoryLines> {
  static const _key = SettingKey('library.categoryLines');

  @override
  CategoryLines build() {
    _load();
    return .one;
  }

  Future<void> choose(CategoryLines lines) async {
    state = lines;
    await ref.read(settingsProvider).setString(_key, lines.name);
  }

  Future<void> _load() async {
    final saved = await ref.read(settingsProvider).getString(_key);
    final lines = CategoryLines.values.asNameMap()[saved];
    if (lines != null && ref.mounted) state = lines;
  }
}

/// The choice of [hidePlayedProvider].
class HidePlayed extends Notifier<bool> {
  static const _key = SettingKey('episodes.hidePlayed');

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
class PlayedEpisodes extends Notifier<Set<EpisodeId>> {
  PlayedEpisodes(this.podcast);

  final Podcast podcast;

  @override
  Set<EpisodeId> build() {
    final history = ref.watch(historyProvider);
    follow(ref, history);
    return history.finishedGuidsOf(podcast);
  }

  @override
  bool updateShouldNotify(Set<EpisodeId> previous, Set<EpisodeId> next) =>
      !setEquals(previous, next);
}

T _value<T>(Ref ref, ValueListenable<T> source) {
  follow(ref, source);
  return source.value;
}
