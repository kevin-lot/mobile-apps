/// The app's services as providers. `main` creates them as overrides, and
/// tests use fakes. A provider not overridden is a setup error.
library;

import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_result/result.dart';
import 'package:shared_storage/settings.dart';

import '../cast/caster.dart';
import '../data/episode_source.dart';
import '../data/podcast_index_client.dart';
import '../library/artworks.dart';
import '../library/backup.dart';
import '../library/cover_seeds.dart';
import '../library/downloads.dart';
import '../library/feed_repository.dart';
import '../library/library_order.dart';
import '../library/opened_link.dart';
import '../library/picked_file.dart';
import '../library/podcast_index_key.dart';
import '../library/storage_space.dart';
import '../library/subscriptions.dart';
import '../library/trending_store.dart';
import '../local/folder_access.dart';
import '../local/folder_failure.dart';
import '../local/local_library.dart';
import '../models/addresses.dart';
import '../models/paths.dart';
import '../playback/episode_player.dart';
import '../playback/listening_history.dart';
import '../playback/playback.dart';
import '../playback/player_chapters.dart';
import '../playback/sleep_timer.dart';
import '../ratings/apple_ratings.dart';

typedef AppExit = Future<void> Function();

/// Where exports go: the Download folder, which any app may write to.
typedef ExportFolder = Future<Directory> Function();

typedef FilePicker = Future<File?> Function();

/// Picks a folder; `null` when cancelled. The system picker, but tests.
typedef FolderPicker = Future<Result<RootFolder?, FolderFailure>> Function({
  RootFolder? initialDirectory,
});

/// Picks a file and reads it as text; `null` when cancelled. The system
/// picker, but tests.
typedef TextFilePicker = Future<Result<String?, PickedFileNotRead>> Function();

/// Ends the app: a restore applies at the next start.
final appExitProvider = Provider<AppExit>(
  (ref) =>
      () async => exit(0),
);

/// The copies of the artworks. `main` gives the ones that the refreshes check.
final artworksProvider = Provider<Artworks>(
  (ref) => Artworks(seeds: ref.watch(coverSeedsProvider)),
);

/// The backup of all the data, and its restore.
final backupsProvider = Provider<Backups>((ref) => _notOverridden('backups'));

/// Google Cast.
final casterProvider = Provider<Caster>((ref) => _notOverridden('caster'));

/// The stored colours of the covers. `main` gives the ones in the
/// database; without it (tests), they are kept in memory only.
final coverSeedsProvider = Provider<CoverSeeds>((ref) => CoverSeeds());

/// The search of Apple and Podcast Index, and the trending podcasts.
final directoryProvider = Provider<PodcastDirectory>(
  (ref) => _notOverridden('directory'),
);

final downloadsProvider = Provider<DownloadManager>(
  (ref) => _notOverridden('downloads'),
);

/// The episode that plays, on the phone or on the Cast speaker.
final episodePlayerProvider = Provider<EpisodePlayer>(
  (ref) => EpisodePlayer(
    caster: ref.watch(casterProvider),
    playback: ref.watch(playbackProvider),
    sleepTimer: ref.watch(sleepTimerProvider),
  ),
);

/// Where a podcast's episodes come from: its folder on the device, or its
/// feed stored in the database.
final episodeSourceProvider = Provider.family<EpisodeSource, FeedUrl>(
  (ref, feedUrl) => feedUrl.isFolder
      ? ref.watch(localLibraryProvider)
      : ref.watch(feedsProvider),
);

final exportFolderProvider = Provider<ExportFolder>(
  (ref) =>
      () async => Directory('/storage/emulated/0/Download'),
);

/// Tells the public podcasts from the private ones.
final feedLookupProvider = Provider<FeedLookup>(
  (ref) => _notOverridden('feedLookup'),
);

/// Online feeds, stored in the database.
final feedsProvider = Provider<FeedRepository>(
  (ref) => _notOverridden('feeds'),
);

/// Picks a file; `null` when cancelled. The system picker, but tests.
final filePickerProvider = Provider<FilePicker>(
  (ref) => () async {
    final picked = await openFile();
    return picked == null ? null : File(picked.path);
  },
);

/// The podcasts folder, once the user picked it.
final folderAccessProvider = Provider<FolderAccess>(
  (ref) => const AndroidFolderAccess(),
);

final folderPickerProvider = Provider<FolderPicker>(
  (ref) => ref.watch(folderAccessProvider).pick,
);

/// Saved listening progress (the player's).
final historyProvider = Provider<ListeningHistory>(
  (ref) => ref.watch(playbackProvider).history,
);

/// The order of the podcasts in the library, that the user sets.
final libraryOrderProvider = Provider<LibraryOrderStore>(
  (ref) => _notOverridden('libraryOrder'),
);

/// The podcasts folder on the device.
final localLibraryProvider = Provider<LocalLibrary>(
  (ref) => _notOverridden('localLibrary'),
);

/// The link that opened the app: Android, but tests.
final openedLinkProvider = Provider<OpenedLink>(
  (ref) => const AndroidOpenedLink(),
);

final playbackProvider = Provider<Playback>(
  (ref) => _notOverridden('playback'),
);

/// The chapters of the episode in the player.
final playerChaptersProvider = Provider<PlayerChapters>(
  (ref) => _notOverridden('playerChapters'),
);

/// The user's Podcast Index key and secret (see the settings).
final podcastIndexKeyProvider = Provider<PodcastIndexKeyStore>(
  (ref) => _notOverridden('podcastIndexKey'),
);

final ratingsProvider = Provider<AppleRatings>(
  (ref) => _notOverridden('ratings'),
);

/// Small user choices, kept across runs.
final settingsProvider = Provider<Settings>(
  (ref) => SharedPreferencesSettings(),
);

/// Stops the playback, on the phone or on the Cast speaker.
final sleepTimerProvider = Provider<SleepTimer>(
  (ref) => _notOverridden('sleepTimer'),
);

/// Free space, checked before downloading.
final storageSpaceProvider = Provider<StorageSpace>(
  (ref) => const DeviceStorageSpace(),
);

final subscriptionsProvider = Provider<SubscriptionStore>(
  (ref) => _notOverridden('subscriptions'),
);

final textFilePickerProvider = Provider<TextFilePicker>((ref) => pickText);

final trendingProvider = Provider<TrendingStore>(
  (ref) => _notOverridden('trending'),
);

Never _notOverridden(String name) =>
    throw UnimplementedError('$name: override it in the ProviderScope');
