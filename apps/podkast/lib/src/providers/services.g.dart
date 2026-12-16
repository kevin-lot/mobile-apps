// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'services.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Ends the app: a restore applies at the next start.

@ProviderFor(appExit)
final appExitProvider = AppExitProvider._();

/// Ends the app: a restore applies at the next start.

final class AppExitProvider
    extends $FunctionalProvider<AppExit, AppExit, AppExit>
    with $Provider<AppExit> {
  /// Ends the app: a restore applies at the next start.
  AppExitProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appExitProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appExitHash();

  @$internal
  @override
  $ProviderElement<AppExit> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppExit create(Ref ref) {
    return appExit(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppExit value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppExit>(value),
    );
  }
}

String _$appExitHash() => r'073fa09c948b4a8b245e104cfda39ea6fdcc20c6';

/// Saves whole podcasts into the device folder.

@ProviderFor(archive)
final archiveProvider = ArchiveProvider._();

/// Saves whole podcasts into the device folder.

final class ArchiveProvider
    extends $FunctionalProvider<PodcastArchive, PodcastArchive, PodcastArchive>
    with $Provider<PodcastArchive> {
  /// Saves whole podcasts into the device folder.
  ArchiveProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'archiveProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$archiveHash();

  @$internal
  @override
  $ProviderElement<PodcastArchive> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PodcastArchive create(Ref ref) {
    return archive(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PodcastArchive value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PodcastArchive>(value),
    );
  }
}

String _$archiveHash() => r'2babad0097e58d17114815f1d34e51ae61eeaeb0';

/// The copies of the artworks. `main` gives the ones that the refreshes check.

@ProviderFor(artworks)
final artworksProvider = ArtworksProvider._();

/// The copies of the artworks. `main` gives the ones that the refreshes check.

final class ArtworksProvider
    extends $FunctionalProvider<Artworks, Artworks, Artworks>
    with $Provider<Artworks> {
  /// The copies of the artworks. `main` gives the ones that the refreshes check.
  ArtworksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'artworksProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$artworksHash();

  @$internal
  @override
  $ProviderElement<Artworks> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Artworks create(Ref ref) {
    return artworks(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Artworks value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Artworks>(value),
    );
  }
}

String _$artworksHash() => r'56975158798a0d4fcbe9cb262b68d1cdc392013a';

/// The backup of all the data, and its restore.

@ProviderFor(backups)
final backupsProvider = BackupsProvider._();

/// The backup of all the data, and its restore.

final class BackupsProvider
    extends $FunctionalProvider<Backups, Backups, Backups>
    with $Provider<Backups> {
  /// The backup of all the data, and its restore.
  BackupsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backupsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backupsHash();

  @$internal
  @override
  $ProviderElement<Backups> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Backups create(Ref ref) {
    return backups(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Backups value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Backups>(value),
    );
  }
}

String _$backupsHash() => r'181f1211d16991b378787e31864f7972b1e672b2';

/// Google Cast (a [NoCaster] where unavailable).

@ProviderFor(caster)
final casterProvider = CasterProvider._();

/// Google Cast (a [NoCaster] where unavailable).

final class CasterProvider extends $FunctionalProvider<Caster, Caster, Caster>
    with $Provider<Caster> {
  /// Google Cast (a [NoCaster] where unavailable).
  CasterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'casterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$casterHash();

  @$internal
  @override
  $ProviderElement<Caster> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Caster create(Ref ref) {
    return caster(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Caster value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Caster>(value),
    );
  }
}

String _$casterHash() => r'10edab04b47249d7be4a42f8f88dd0544a01a2fe';

/// The stored colours of the covers. `main` gives the ones in the
/// database; without it (tests), they are kept in memory only.

@ProviderFor(coverSeeds)
final coverSeedsProvider = CoverSeedsProvider._();

/// The stored colours of the covers. `main` gives the ones in the
/// database; without it (tests), they are kept in memory only.

final class CoverSeedsProvider
    extends $FunctionalProvider<CoverSeeds, CoverSeeds, CoverSeeds>
    with $Provider<CoverSeeds> {
  /// The stored colours of the covers. `main` gives the ones in the
  /// database; without it (tests), they are kept in memory only.
  CoverSeedsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'coverSeedsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$coverSeedsHash();

  @$internal
  @override
  $ProviderElement<CoverSeeds> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CoverSeeds create(Ref ref) {
    return coverSeeds(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CoverSeeds value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CoverSeeds>(value),
    );
  }
}

String _$coverSeedsHash() => r'63af5da5bedd6317584c453cafb1925a6b5aaa91';

/// Podcast Index search and trending.

@ProviderFor(directory)
final directoryProvider = DirectoryProvider._();

/// Podcast Index search and trending.

final class DirectoryProvider
    extends
        $FunctionalProvider<
          PodcastDirectory,
          PodcastDirectory,
          PodcastDirectory
        >
    with $Provider<PodcastDirectory> {
  /// Podcast Index search and trending.
  DirectoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'directoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$directoryHash();

  @$internal
  @override
  $ProviderElement<PodcastDirectory> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PodcastDirectory create(Ref ref) {
    return directory(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PodcastDirectory value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PodcastDirectory>(value),
    );
  }
}

String _$directoryHash() => r'c4a5eba018ceb36a6e54cf464d64c2d944e546dc';

@ProviderFor(downloads)
final downloadsProvider = DownloadsProvider._();

final class DownloadsProvider
    extends
        $FunctionalProvider<DownloadManager, DownloadManager, DownloadManager>
    with $Provider<DownloadManager> {
  DownloadsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'downloadsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$downloadsHash();

  @$internal
  @override
  $ProviderElement<DownloadManager> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DownloadManager create(Ref ref) {
    return downloads(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DownloadManager value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DownloadManager>(value),
    );
  }
}

String _$downloadsHash() => r'3e393733254c06e98a80374edbdc3346ce34c699';

/// Where a podcast's episodes come from: its folder on the device, or its
/// feed stored in the database.

@ProviderFor(episodeSource)
final episodeSourceProvider = EpisodeSourceFamily._();

/// Where a podcast's episodes come from: its folder on the device, or its
/// feed stored in the database.

final class EpisodeSourceProvider
    extends $FunctionalProvider<EpisodeSource, EpisodeSource, EpisodeSource>
    with $Provider<EpisodeSource> {
  /// Where a podcast's episodes come from: its folder on the device, or its
  /// feed stored in the database.
  EpisodeSourceProvider._({
    required EpisodeSourceFamily super.from,
    required Uri super.argument,
  }) : super(
         retry: null,
         name: r'episodeSourceProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$episodeSourceHash();

  @override
  String toString() {
    return r'episodeSourceProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<EpisodeSource> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  EpisodeSource create(Ref ref) {
    final argument = this.argument as Uri;
    return episodeSource(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EpisodeSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EpisodeSource>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is EpisodeSourceProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$episodeSourceHash() => r'8c7e098f2bc1f1c755b5fc4f9b16837446cffd94';

/// Where a podcast's episodes come from: its folder on the device, or its
/// feed stored in the database.

final class EpisodeSourceFamily extends $Family
    with $FunctionalFamilyOverride<EpisodeSource, Uri> {
  EpisodeSourceFamily._()
    : super(
        retry: null,
        name: r'episodeSourceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// Where a podcast's episodes come from: its folder on the device, or its
  /// feed stored in the database.

  EpisodeSourceProvider call(Uri feedUrl) =>
      EpisodeSourceProvider._(argument: feedUrl, from: this);

  @override
  String toString() => r'episodeSourceProvider';
}

@ProviderFor(exportFolder)
final exportFolderProvider = ExportFolderProvider._();

final class ExportFolderProvider
    extends $FunctionalProvider<ExportFolder, ExportFolder, ExportFolder>
    with $Provider<ExportFolder> {
  ExportFolderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exportFolderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exportFolderHash();

  @$internal
  @override
  $ProviderElement<ExportFolder> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ExportFolder create(Ref ref) {
    return exportFolder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExportFolder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExportFolder>(value),
    );
  }
}

String _$exportFolderHash() => r'3adaf0a4d5f181a376e5d45c6574d0bafcba75e1';

/// Online feeds, stored in the database.

@ProviderFor(feeds)
final feedsProvider = FeedsProvider._();

/// Online feeds, stored in the database.

final class FeedsProvider
    extends $FunctionalProvider<FeedRepository, FeedRepository, FeedRepository>
    with $Provider<FeedRepository> {
  /// Online feeds, stored in the database.
  FeedsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'feedsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$feedsHash();

  @$internal
  @override
  $ProviderElement<FeedRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FeedRepository create(Ref ref) {
    return feeds(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FeedRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FeedRepository>(value),
    );
  }
}

String _$feedsHash() => r'aaf7062f9476fa7a385140645a21b1611825a897';

/// Picks a file; `null` when cancelled. The system picker, but tests.

@ProviderFor(filePathPicker)
final filePathPickerProvider = FilePathPickerProvider._();

/// Picks a file; `null` when cancelled. The system picker, but tests.

final class FilePathPickerProvider
    extends $FunctionalProvider<FilePathPicker, FilePathPicker, FilePathPicker>
    with $Provider<FilePathPicker> {
  /// Picks a file; `null` when cancelled. The system picker, but tests.
  FilePathPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'filePathPickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$filePathPickerHash();

  @$internal
  @override
  $ProviderElement<FilePathPicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FilePathPicker create(Ref ref) {
    return filePathPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FilePathPicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FilePathPicker>(value),
    );
  }
}

String _$filePathPickerHash() => r'22d706239849ac95186ec27053f41ad41715ed21';

/// The podcasts folder, once the user picked it.

@ProviderFor(folderAccess)
final folderAccessProvider = FolderAccessProvider._();

/// The podcasts folder, once the user picked it.

final class FolderAccessProvider
    extends $FunctionalProvider<FolderAccess, FolderAccess, FolderAccess>
    with $Provider<FolderAccess> {
  /// The podcasts folder, once the user picked it.
  FolderAccessProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'folderAccessProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$folderAccessHash();

  @$internal
  @override
  $ProviderElement<FolderAccess> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FolderAccess create(Ref ref) {
    return folderAccess(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FolderAccess value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FolderAccess>(value),
    );
  }
}

String _$folderAccessHash() => r'767c7f11c819c228d333305ca23169378806f33c';

@ProviderFor(folderPicker)
final folderPickerProvider = FolderPickerProvider._();

final class FolderPickerProvider
    extends $FunctionalProvider<FolderPicker, FolderPicker, FolderPicker>
    with $Provider<FolderPicker> {
  FolderPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'folderPickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$folderPickerHash();

  @$internal
  @override
  $ProviderElement<FolderPicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  FolderPicker create(Ref ref) {
    return folderPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FolderPicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FolderPicker>(value),
    );
  }
}

String _$folderPickerHash() => r'872a4cf86116f8ce93194e0c5fe3f928a939f7dd';

/// Saved listening progress (the player's).

@ProviderFor(history)
final historyProvider = HistoryProvider._();

/// Saved listening progress (the player's).

final class HistoryProvider
    extends
        $FunctionalProvider<
          ListeningHistory,
          ListeningHistory,
          ListeningHistory
        >
    with $Provider<ListeningHistory> {
  /// Saved listening progress (the player's).
  HistoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historyHash();

  @$internal
  @override
  $ProviderElement<ListeningHistory> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ListeningHistory create(Ref ref) {
    return history(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ListeningHistory value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ListeningHistory>(value),
    );
  }
}

String _$historyHash() => r'dbc70c1c1872b009ca8fa0e92bbd0af8dfd38dba';

/// The order of the podcasts in the library, that the user sets.

@ProviderFor(libraryOrder)
final libraryOrderProvider = LibraryOrderProvider._();

/// The order of the podcasts in the library, that the user sets.

final class LibraryOrderProvider
    extends
        $FunctionalProvider<
          LibraryOrderStore,
          LibraryOrderStore,
          LibraryOrderStore
        >
    with $Provider<LibraryOrderStore> {
  /// The order of the podcasts in the library, that the user sets.
  LibraryOrderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryOrderProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryOrderHash();

  @$internal
  @override
  $ProviderElement<LibraryOrderStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  LibraryOrderStore create(Ref ref) {
    return libraryOrder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LibraryOrderStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LibraryOrderStore>(value),
    );
  }
}

String _$libraryOrderHash() => r'ed72eb9f916f1692b6e54aab1111ffe66fb0a31e';

/// The podcasts folder on the device.

@ProviderFor(localLibrary)
final localLibraryProvider = LocalLibraryProvider._();

/// The podcasts folder on the device.

final class LocalLibraryProvider
    extends $FunctionalProvider<LocalLibrary, LocalLibrary, LocalLibrary>
    with $Provider<LocalLibrary> {
  /// The podcasts folder on the device.
  LocalLibraryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localLibraryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localLibraryHash();

  @$internal
  @override
  $ProviderElement<LocalLibrary> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LocalLibrary create(Ref ref) {
    return localLibrary(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalLibrary value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalLibrary>(value),
    );
  }
}

String _$localLibraryHash() => r'9411ed2b6629822d2aef8a39256db2a9aa10fc10';

@ProviderFor(playback)
final playbackProvider = PlaybackProvider._();

final class PlaybackProvider
    extends $FunctionalProvider<Playback, Playback, Playback>
    with $Provider<Playback> {
  PlaybackProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackHash();

  @$internal
  @override
  $ProviderElement<Playback> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Playback create(Ref ref) {
    return playback(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Playback value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Playback>(value),
    );
  }
}

String _$playbackHash() => r'c192ee3429fb532d099b9256744efc51dfbca85d';

/// The chapters of the episode in the player.

@ProviderFor(playerChapters)
final playerChaptersProvider = PlayerChaptersProvider._();

/// The chapters of the episode in the player.

final class PlayerChaptersProvider
    extends $FunctionalProvider<PlayerChapters, PlayerChapters, PlayerChapters>
    with $Provider<PlayerChapters> {
  /// The chapters of the episode in the player.
  PlayerChaptersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playerChaptersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playerChaptersHash();

  @$internal
  @override
  $ProviderElement<PlayerChapters> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlayerChapters create(Ref ref) {
    return playerChapters(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlayerChapters value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlayerChapters>(value),
    );
  }
}

String _$playerChaptersHash() => r'6d130f2de74b2203f77df12d9979d657701eb087';

/// The user's Podcast Index key and secret (see the settings).

@ProviderFor(podcastIndexKey)
final podcastIndexKeyProvider = PodcastIndexKeyProvider._();

/// The user's Podcast Index key and secret (see the settings).

final class PodcastIndexKeyProvider
    extends
        $FunctionalProvider<
          PodcastIndexKeyStore,
          PodcastIndexKeyStore,
          PodcastIndexKeyStore
        >
    with $Provider<PodcastIndexKeyStore> {
  /// The user's Podcast Index key and secret (see the settings).
  PodcastIndexKeyProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'podcastIndexKeyProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$podcastIndexKeyHash();

  @$internal
  @override
  $ProviderElement<PodcastIndexKeyStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PodcastIndexKeyStore create(Ref ref) {
    return podcastIndexKey(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PodcastIndexKeyStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PodcastIndexKeyStore>(value),
    );
  }
}

String _$podcastIndexKeyHash() => r'8c7c7b8ca81adbae53bfec0b4801150d020efd31';

@ProviderFor(ratings)
final ratingsProvider = RatingsProvider._();

final class RatingsProvider
    extends $FunctionalProvider<AppleRatings, AppleRatings, AppleRatings>
    with $Provider<AppleRatings> {
  RatingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'ratingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$ratingsHash();

  @$internal
  @override
  $ProviderElement<AppleRatings> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppleRatings create(Ref ref) {
    return ratings(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppleRatings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppleRatings>(value),
    );
  }
}

String _$ratingsHash() => r'1d2ee6946dd458a3df27218e47c3da446b901d87';

/// Small user choices, kept across runs.

@ProviderFor(settings)
final settingsProvider = SettingsProvider._();

/// Small user choices, kept across runs.

final class SettingsProvider
    extends $FunctionalProvider<Settings, Settings, Settings>
    with $Provider<Settings> {
  /// Small user choices, kept across runs.
  SettingsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsHash();

  @$internal
  @override
  $ProviderElement<Settings> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Settings create(Ref ref) {
    return settings(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Settings value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Settings>(value),
    );
  }
}

String _$settingsHash() => r'46eae10be7445761a771d003a20b943780735c32';

/// Free space, checked before downloading.

@ProviderFor(storageSpace)
final storageSpaceProvider = StorageSpaceProvider._();

/// Free space, checked before downloading.

final class StorageSpaceProvider
    extends $FunctionalProvider<StorageSpace, StorageSpace, StorageSpace>
    with $Provider<StorageSpace> {
  /// Free space, checked before downloading.
  StorageSpaceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'storageSpaceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$storageSpaceHash();

  @$internal
  @override
  $ProviderElement<StorageSpace> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StorageSpace create(Ref ref) {
    return storageSpace(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StorageSpace value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StorageSpace>(value),
    );
  }
}

String _$storageSpaceHash() => r'246aafae07e7f9574595823aa4f4d5f34acb282f';

@ProviderFor(subscriptions)
final subscriptionsProvider = SubscriptionsProvider._();

final class SubscriptionsProvider
    extends
        $FunctionalProvider<
          SubscriptionStore,
          SubscriptionStore,
          SubscriptionStore
        >
    with $Provider<SubscriptionStore> {
  SubscriptionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscriptionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscriptionsHash();

  @$internal
  @override
  $ProviderElement<SubscriptionStore> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SubscriptionStore create(Ref ref) {
    return subscriptions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubscriptionStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubscriptionStore>(value),
    );
  }
}

String _$subscriptionsHash() => r'8e25771e442188387aa6e55a6653a1156bda0c59';

@ProviderFor(textFilePicker)
final textFilePickerProvider = TextFilePickerProvider._();

final class TextFilePickerProvider
    extends $FunctionalProvider<TextFilePicker, TextFilePicker, TextFilePicker>
    with $Provider<TextFilePicker> {
  TextFilePickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'textFilePickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$textFilePickerHash();

  @$internal
  @override
  $ProviderElement<TextFilePicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TextFilePicker create(Ref ref) {
    return textFilePicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TextFilePicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TextFilePicker>(value),
    );
  }
}

String _$textFilePickerHash() => r'e1edcd787614c7064fbe6ddf7150d94d6d312c23';

@ProviderFor(trending)
final trendingProvider = TrendingProvider._();

final class TrendingProvider
    extends $FunctionalProvider<TrendingStore, TrendingStore, TrendingStore>
    with $Provider<TrendingStore> {
  TrendingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trendingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trendingHash();

  @$internal
  @override
  $ProviderElement<TrendingStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TrendingStore create(Ref ref) {
    return trending(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TrendingStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TrendingStore>(value),
    );
  }
}

String _$trendingHash() => r'a647c2c71f6bd6d40d46359376defbc8269a2984';
