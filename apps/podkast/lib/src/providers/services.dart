/// The app's services as providers. `main` creates them as overrides, and
/// tests use fakes. A provider not overridden is a setup error.
library;

import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../cast/caster.dart';
import '../data/episode_source.dart';
import '../data/podcast_index_client.dart';
import '../library/artworks.dart';
import '../library/backup.dart';
import '../library/cover_seeds.dart';
import '../library/downloads.dart';
import '../library/feed_repository.dart';
import '../library/library_order.dart';
import '../library/podcast_archive.dart';
import '../library/podcast_index_key.dart';
import '../library/settings.dart';
import '../library/storage_space.dart';
import '../library/subscriptions.dart';
import '../library/trending_store.dart';
import '../local/folder_access.dart';
import '../local/local_library.dart';
import '../playback/listening_history.dart';
import '../playback/playback.dart';
import '../playback/player_chapters.dart';
import '../ratings/apple_ratings.dart';

part 'services.g.dart';

typedef AppExit = Future<void> Function();

/// Where exports go: the Download folder, which any app may write to.
typedef ExportFolder = Future<String> Function();

typedef FilePathPicker = Future<String?> Function();

/// Picks a folder; `null` when cancelled. The system picker, but tests.
typedef FolderPicker = Future<String?> Function({String? initialDirectory});

/// Picks a file and reads it as text; `null` when cancelled. The system
/// picker, but tests.
typedef TextFilePicker = Future<String?> Function();

/// Ends the app: a restore applies at the next start.
@Riverpod(keepAlive: true)
AppExit appExit(Ref ref) =>
    () async => exit(0);

/// Saves whole podcasts into the device folder.
@Riverpod(keepAlive: true)
PodcastArchive archive(Ref ref) => _notOverridden('archive');

/// The copies of the artworks. `main` gives the ones that the refreshes check.
@Riverpod(keepAlive: true)
Artworks artworks(Ref ref) => Artworks(seeds: ref.watch(coverSeedsProvider));

/// The backup of all the data, and its restore.
@Riverpod(keepAlive: true)
Backups backups(Ref ref) => _notOverridden('backups');

/// Google Cast (a [NoCaster] where unavailable).
@Riverpod(keepAlive: true)
Caster caster(Ref ref) => _notOverridden('caster');

/// The stored colours of the covers. `main` gives the ones in the
/// database; without it (tests), they are kept in memory only.
@Riverpod(keepAlive: true)
CoverSeeds coverSeeds(Ref ref) => CoverSeeds();

/// Podcast Index search and trending.
@Riverpod(keepAlive: true)
PodcastDirectory directory(Ref ref) => _notOverridden('directory');

@Riverpod(keepAlive: true)
DownloadManager downloads(Ref ref) => _notOverridden('downloads');

/// Where a podcast's episodes come from: its folder on the device, or its
/// feed stored in the database.
@Riverpod(keepAlive: true)
EpisodeSource episodeSource(Ref ref, Uri feedUrl) => feedUrl.isScheme('file')
    ? ref.watch(localLibraryProvider)
    : ref.watch(feedsProvider);

@Riverpod(keepAlive: true)
ExportFolder exportFolder(Ref ref) =>
    () async => '/storage/emulated/0/Download';

/// Online feeds, stored in the database.
@Riverpod(keepAlive: true)
FeedRepository feeds(Ref ref) => _notOverridden('feeds');

/// Picks a file; `null` when cancelled. The system picker, but tests.
@Riverpod(keepAlive: true)
FilePathPicker filePathPicker(Ref ref) =>
    () async => (await openFile())?.path;

/// The podcasts folder, once the user picked it.
@Riverpod(keepAlive: true)
FolderAccess folderAccess(Ref ref) => const AndroidFolderAccess();

@Riverpod(keepAlive: true)
FolderPicker folderPicker(Ref ref) => ref.watch(folderAccessProvider).pick;

/// Saved listening progress (the player's).
@Riverpod(keepAlive: true)
ListeningHistory history(Ref ref) => ref.watch(playbackProvider).history;

/// The order of the podcasts in the library, that the user sets.
@Riverpod(keepAlive: true)
LibraryOrderStore libraryOrder(Ref ref) => _notOverridden('libraryOrder');

/// The podcasts folder on the device.
@Riverpod(keepAlive: true)
LocalLibrary localLibrary(Ref ref) => _notOverridden('localLibrary');

@Riverpod(keepAlive: true)
Playback playback(Ref ref) => _notOverridden('playback');

/// The chapters of the episode in the player.
@Riverpod(keepAlive: true)
PlayerChapters playerChapters(Ref ref) => _notOverridden('playerChapters');

/// The user's Podcast Index key and secret (see the settings).
@Riverpod(keepAlive: true)
PodcastIndexKeyStore podcastIndexKey(Ref ref) =>
    _notOverridden('podcastIndexKey');

@Riverpod(keepAlive: true)
AppleRatings ratings(Ref ref) => _notOverridden('ratings');

/// Small user choices, kept across runs.
@Riverpod(keepAlive: true)
Settings settings(Ref ref) => SharedPreferencesSettings();

/// Free space, checked before downloading.
@Riverpod(keepAlive: true)
StorageSpace storageSpace(Ref ref) => const DeviceStorageSpace();

@Riverpod(keepAlive: true)
SubscriptionStore subscriptions(Ref ref) => _notOverridden('subscriptions');

@Riverpod(keepAlive: true)
TextFilePicker textFilePicker(Ref ref) =>
    () async => (await openFile())?.readAsString();

@Riverpod(keepAlive: true)
TrendingStore trending(Ref ref) => _notOverridden('trending');

Never _notOverridden(String name) =>
    throw UnimplementedError('$name: override it in the ProviderScope');
