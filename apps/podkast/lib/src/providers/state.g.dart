// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The save to the device of [podcast] in progress, or null. A snapshot:
/// the job itself changes in place. [stopping]: Stop was tapped.

@ProviderFor(archiveProgress)
final archiveProgressProvider = ArchiveProgressFamily._();

/// The save to the device of [podcast] in progress, or null. A snapshot:
/// the job itself changes in place. [stopping]: Stop was tapped.

final class ArchiveProgressProvider
    extends
        $FunctionalProvider<
          ({int handled, bool stopping, int total, DateTime? waitingUntil})?,
          ({int handled, bool stopping, int total, DateTime? waitingUntil})?,
          ({int handled, bool stopping, int total, DateTime? waitingUntil})?
        >
    with
        $Provider<
          ({int handled, bool stopping, int total, DateTime? waitingUntil})?
        > {
  /// The save to the device of [podcast] in progress, or null. A snapshot:
  /// the job itself changes in place. [stopping]: Stop was tapped.
  ArchiveProgressProvider._({
    required ArchiveProgressFamily super.from,
    required Podcast super.argument,
  }) : super(
         retry: null,
         name: r'archiveProgressProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$archiveProgressHash();

  @override
  String toString() {
    return r'archiveProgressProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<
    ({int handled, bool stopping, int total, DateTime? waitingUntil})?
  >
  $createElement($ProviderPointer pointer) => $ProviderElement(pointer);

  @override
  ({int handled, bool stopping, int total, DateTime? waitingUntil})? create(
    Ref ref,
  ) {
    final argument = this.argument as Podcast;
    return archiveProgress(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(
    ({int handled, bool stopping, int total, DateTime? waitingUntil})? value,
  ) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<
            ({int handled, bool stopping, int total, DateTime? waitingUntil})?
          >(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ArchiveProgressProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$archiveProgressHash() => r'c7237d366f22bea9b7f25105b29e196cf3b9444c';

/// The save to the device of [podcast] in progress, or null. A snapshot:
/// the job itself changes in place. [stopping]: Stop was tapped.

final class ArchiveProgressFamily extends $Family
    with
        $FunctionalFamilyOverride<
          ({int handled, bool stopping, int total, DateTime? waitingUntil})?,
          Podcast
        > {
  ArchiveProgressFamily._()
    : super(
        retry: null,
        name: r'archiveProgressProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The save to the device of [podcast] in progress, or null. A snapshot:
  /// the job itself changes in place. [stopping]: Stop was tapped.

  ArchiveProgressProvider call(Podcast podcast) =>
      ArchiveProgressProvider._(argument: podcast, from: this);

  @override
  String toString() => r'archiveProgressProvider';
}

/// How many times the image at [url] changed: what shows it watches this.

@ProviderFor(artworkRevision)
final artworkRevisionProvider = ArtworkRevisionFamily._();

/// How many times the image at [url] changed: what shows it watches this.

final class ArtworkRevisionProvider extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// How many times the image at [url] changed: what shows it watches this.
  ArtworkRevisionProvider._({
    required ArtworkRevisionFamily super.from,
    required Uri super.argument,
  }) : super(
         retry: null,
         name: r'artworkRevisionProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$artworkRevisionHash();

  @override
  String toString() {
    return r'artworkRevisionProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    final argument = this.argument as Uri;
    return artworkRevision(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ArtworkRevisionProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$artworkRevisionHash() => r'c5c91bbede49a8607fec2e03648e3340a3ed301f';

/// How many times the image at [url] changed: what shows it watches this.

final class ArtworkRevisionFamily extends $Family
    with $FunctionalFamilyOverride<int, Uri> {
  ArtworkRevisionFamily._()
    : super(
        retry: null,
        name: r'artworkRevisionProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// How many times the image at [url] changed: what shows it watches this.

  ArtworkRevisionProvider call(Uri url) =>
      ArtworkRevisionProvider._(argument: url, from: this);

  @override
  String toString() => r'artworkRevisionProvider';
}

@ProviderFor(castState)
final castStateProvider = CastStateProvider._();

final class CastStateProvider
    extends $FunctionalProvider<CastState, CastState, CastState>
    with $Provider<CastState> {
  CastStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'castStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$castStateHash();

  @$internal
  @override
  $ProviderElement<CastState> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CastState create(Ref ref) {
    return castState(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CastState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CastState>(value),
    );
  }
}

String _$castStateHash() => r'0dd891e5bf47523f0bfcfedc869196d44668947a';

/// The chapters of the episode in the player, in order; empty without.

@ProviderFor(chapters)
final chaptersProvider = ChaptersProvider._();

/// The chapters of the episode in the player, in order; empty without.

final class ChaptersProvider
    extends $FunctionalProvider<List<Chapter>, List<Chapter>, List<Chapter>>
    with $Provider<List<Chapter>> {
  /// The chapters of the episode in the player, in order; empty without.
  ChaptersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'chaptersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$chaptersHash();

  @$internal
  @override
  $ProviderElement<List<Chapter>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<Chapter> create(Ref ref) {
    return chapters(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<Chapter> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<Chapter>>(value),
    );
  }
}

String _$chaptersHash() => r'866ff1361b2b86a54f54fe98d733c595c6fb0d52';

/// The chapter that plays now, on the phone or on the Cast speaker.

@ProviderFor(currentChapter)
final currentChapterProvider = CurrentChapterProvider._();

/// The chapter that plays now, on the phone or on the Cast speaker.

final class CurrentChapterProvider
    extends $FunctionalProvider<Chapter?, Chapter?, Chapter?>
    with $Provider<Chapter?> {
  /// The chapter that plays now, on the phone or on the Cast speaker.
  CurrentChapterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentChapterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentChapterHash();

  @$internal
  @override
  $ProviderElement<Chapter?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Chapter? create(Ref ref) {
    return currentChapter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Chapter? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Chapter?>(value),
    );
  }
}

String _$currentChapterHash() => r'469d4d0fc355f5b06051fc1edf4389b01916fd4f';

/// The speed and boost of the podcast in the player, or null.

@ProviderFor(currentSound)
final currentSoundProvider = CurrentSoundProvider._();

/// The speed and boost of the podcast in the player, or null.

final class CurrentSoundProvider
    extends $FunctionalProvider<PodcastSound?, PodcastSound?, PodcastSound?>
    with $Provider<PodcastSound?> {
  /// The speed and boost of the podcast in the player, or null.
  CurrentSoundProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentSoundProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentSoundHash();

  @$internal
  @override
  $ProviderElement<PodcastSound?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PodcastSound? create(Ref ref) {
    return currentSound(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PodcastSound? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PodcastSound?>(value),
    );
  }
}

String _$currentSoundHash() => r'c66e88ea8ee014cd43393bfc724a929a99c03f54';

/// One episode's download, or null.

@ProviderFor(downloadInfo)
final downloadInfoProvider = DownloadInfoFamily._();

/// One episode's download, or null.

final class DownloadInfoProvider
    extends $FunctionalProvider<DownloadInfo?, DownloadInfo?, DownloadInfo?>
    with $Provider<DownloadInfo?> {
  /// One episode's download, or null.
  DownloadInfoProvider._({
    required DownloadInfoFamily super.from,
    required PodcastEpisode super.argument,
  }) : super(
         retry: null,
         name: r'downloadInfoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$downloadInfoHash();

  @override
  String toString() {
    return r'downloadInfoProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<DownloadInfo?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DownloadInfo? create(Ref ref) {
    final argument = this.argument as PodcastEpisode;
    return downloadInfo(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DownloadInfo? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DownloadInfo?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is DownloadInfoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$downloadInfoHash() => r'bdc6c0ed95b02a3c4964b781f5212d4edeac40d5';

/// One episode's download, or null.

final class DownloadInfoFamily extends $Family
    with $FunctionalFamilyOverride<DownloadInfo?, PodcastEpisode> {
  DownloadInfoFamily._()
    : super(
        retry: null,
        name: r'downloadInfoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One episode's download, or null.

  DownloadInfoProvider call(PodcastEpisode item) =>
      DownloadInfoProvider._(argument: item, from: this);

  @override
  String toString() => r'downloadInfoProvider';
}

/// Every download, most recent first, and the space used.

@ProviderFor(downloadList)
final downloadListProvider = DownloadListProvider._();

/// Every download, most recent first, and the space used.

final class DownloadListProvider
    extends
        $FunctionalProvider<
          ({List<DownloadInfo> all, int bytesOnDisk}),
          ({List<DownloadInfo> all, int bytesOnDisk}),
          ({List<DownloadInfo> all, int bytesOnDisk})
        >
    with $Provider<({List<DownloadInfo> all, int bytesOnDisk})> {
  /// Every download, most recent first, and the space used.
  DownloadListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'downloadListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$downloadListHash();

  @$internal
  @override
  $ProviderElement<({List<DownloadInfo> all, int bytesOnDisk})> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ({List<DownloadInfo> all, int bytesOnDisk}) create(Ref ref) {
    return downloadList(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(
    ({List<DownloadInfo> all, int bytesOnDisk}) value,
  ) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<({List<DownloadInfo> all, int bytesOnDisk})>(
            value,
          ),
    );
  }
}

String _$downloadListHash() => r'3e787e0e4e2799b33e38c8cd6f98c98939a473fb';

/// Saved progress of one episode.

@ProviderFor(episodeProgress)
final episodeProgressProvider = EpisodeProgressFamily._();

/// Saved progress of one episode.

final class EpisodeProgressProvider
    extends
        $FunctionalProvider<
          EpisodeProgress?,
          EpisodeProgress?,
          EpisodeProgress?
        >
    with $Provider<EpisodeProgress?> {
  /// Saved progress of one episode.
  EpisodeProgressProvider._({
    required EpisodeProgressFamily super.from,
    required PodcastEpisode super.argument,
  }) : super(
         retry: null,
         name: r'episodeProgressProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$episodeProgressHash();

  @override
  String toString() {
    return r'episodeProgressProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<EpisodeProgress?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  EpisodeProgress? create(Ref ref) {
    final argument = this.argument as PodcastEpisode;
    return episodeProgress(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EpisodeProgress? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EpisodeProgress?>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is EpisodeProgressProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$episodeProgressHash() => r'925b5083053f02a0e916e8535100d46ef6ccb3f5';

/// Saved progress of one episode.

final class EpisodeProgressFamily extends $Family
    with $FunctionalFamilyOverride<EpisodeProgress?, PodcastEpisode> {
  EpisodeProgressFamily._()
    : super(
        retry: null,
        name: r'episodeProgressProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Saved progress of one episode.

  EpisodeProgressProvider call(PodcastEpisode item) =>
      EpisodeProgressProvider._(argument: item, from: this);

  @override
  String toString() => r'episodeProgressProvider';
}

/// Whether the app can show the images of [folder].

@ProviderFor(folderImages)
final folderImagesProvider = FolderImagesFamily._();

/// Whether the app can show the images of [folder].

final class FolderImagesProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  /// Whether the app can show the images of [folder].
  FolderImagesProvider._({
    required FolderImagesFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'folderImagesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$folderImagesHash();

  @override
  String toString() {
    return r'folderImagesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    final argument = this.argument as String;
    return folderImages(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FolderImagesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$folderImagesHash() => r'7fcd046d6199286646e8b43771f36b13afa45f66';

/// Whether the app can show the images of [folder].

final class FolderImagesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<bool>, String> {
  FolderImagesFamily._()
    : super(
        retry: null,
        name: r'folderImagesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Whether the app can show the images of [folder].

  FolderImagesProvider call(String folder) =>
      FolderImagesProvider._(argument: folder, from: this);

  @override
  String toString() => r'folderImagesProvider';
}

@ProviderFor(isSubscribed)
final isSubscribedProvider = IsSubscribedFamily._();

final class IsSubscribedProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  IsSubscribedProvider._({
    required IsSubscribedFamily super.from,
    required Uri super.argument,
  }) : super(
         retry: null,
         name: r'isSubscribedProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$isSubscribedHash();

  @override
  String toString() {
    return r'isSubscribedProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    final argument = this.argument as Uri;
    return isSubscribed(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is IsSubscribedProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$isSubscribedHash() => r'c24d776cd7ca8b738c2cf8bd1a23ca6672d8e68f';

final class IsSubscribedFamily extends $Family
    with $FunctionalFamilyOverride<bool, Uri> {
  IsSubscribedFamily._()
    : super(
        retry: null,
        name: r'isSubscribedProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  IsSubscribedProvider call(Uri feedUrl) =>
      IsSubscribedProvider._(argument: feedUrl, from: this);

  @override
  String toString() => r'isSubscribedProvider';
}

@ProviderFor(localFolder)
final localFolderProvider = LocalFolderProvider._();

final class LocalFolderProvider
    extends
        $FunctionalProvider<
          LocalFolderState,
          LocalFolderState,
          LocalFolderState
        >
    with $Provider<LocalFolderState> {
  LocalFolderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localFolderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localFolderHash();

  @$internal
  @override
  $ProviderElement<LocalFolderState> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LocalFolderState create(Ref ref) {
    return localFolder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalFolderState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalFolderState>(value),
    );
  }
}

String _$localFolderHash() => r'e722f35b2aa6b38f9c3d90552e13b669991f13b6';

/// The episode in the player, or null.

@ProviderFor(nowPlaying)
final nowPlayingProvider = NowPlayingProvider._();

/// The episode in the player, or null.

final class NowPlayingProvider
    extends
        $FunctionalProvider<PodcastEpisode?, PodcastEpisode?, PodcastEpisode?>
    with $Provider<PodcastEpisode?> {
  /// The episode in the player, or null.
  NowPlayingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowPlayingProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowPlayingHash();

  @$internal
  @override
  $ProviderElement<PodcastEpisode?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PodcastEpisode? create(Ref ref) {
    return nowPlaying(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PodcastEpisode? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PodcastEpisode?>(value),
    );
  }
}

String _$nowPlayingHash() => r'58ef9508a21a093f64d56bed3605512aba853fe5';

/// Where playback is, updated several times a second.

@ProviderFor(playbackPosition)
final playbackPositionProvider = PlaybackPositionProvider._();

/// Where playback is, updated several times a second.

final class PlaybackPositionProvider
    extends $FunctionalProvider<Duration, Duration, Duration>
    with $Provider<Duration> {
  /// Where playback is, updated several times a second.
  PlaybackPositionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackPositionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackPositionHash();

  @$internal
  @override
  $ProviderElement<Duration> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Duration create(Ref ref) {
    return playbackPosition(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Duration value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Duration>(value),
    );
  }
}

String _$playbackPositionHash() => r'94a37dc703cece50d202711c61740c3774deafa5';

@ProviderFor(playbackStatus)
final playbackStatusProvider = PlaybackStatusProvider._();

final class PlaybackStatusProvider
    extends $FunctionalProvider<PlaybackStatus, PlaybackStatus, PlaybackStatus>
    with $Provider<PlaybackStatus> {
  PlaybackStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playbackStatusProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playbackStatusHash();

  @$internal
  @override
  $ProviderElement<PlaybackStatus> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PlaybackStatus create(Ref ref) {
    return playbackStatus(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlaybackStatus value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlaybackStatus>(value),
    );
  }
}

String _$playbackStatusHash() => r'177b80ad9aeb7ebef3fc6ce2a8ad030cc4e3447c';

/// The played share of the episode, 0 to 1, on the phone or on the Cast
/// speaker. 0 while the length is not known.

@ProviderFor(playedFraction)
final playedFractionProvider = PlayedFractionProvider._();

/// The played share of the episode, 0 to 1, on the phone or on the Cast
/// speaker. 0 while the length is not known.

final class PlayedFractionProvider
    extends $FunctionalProvider<double, double, double>
    with $Provider<double> {
  /// The played share of the episode, 0 to 1, on the phone or on the Cast
  /// speaker. 0 while the length is not known.
  PlayedFractionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playedFractionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playedFractionHash();

  @$internal
  @override
  $ProviderElement<double> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  double create(Ref ref) {
    return playedFraction(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$playedFractionHash() => r'bd2d50c7f3e567a94070f3ff9949154cc7aa40e0';

/// The user's Podcast Index key; null when not set.

@ProviderFor(podcastIndexCredentials)
final podcastIndexCredentialsProvider = PodcastIndexCredentialsProvider._();

/// The user's Podcast Index key; null when not set.

final class PodcastIndexCredentialsProvider
    extends
        $FunctionalProvider<
          PodcastIndexCredentials?,
          PodcastIndexCredentials?,
          PodcastIndexCredentials?
        >
    with $Provider<PodcastIndexCredentials?> {
  /// The user's Podcast Index key; null when not set.
  PodcastIndexCredentialsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'podcastIndexCredentialsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$podcastIndexCredentialsHash();

  @$internal
  @override
  $ProviderElement<PodcastIndexCredentials?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PodcastIndexCredentials? create(Ref ref) {
    return podcastIndexCredentials(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PodcastIndexCredentials? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PodcastIndexCredentials?>(value),
    );
  }
}

String _$podcastIndexCredentialsHash() =>
    r'e9c5c2b022228291ae20ee53f0539f46e04b2c23';

@ProviderFor(sleepTimer)
final sleepTimerProvider = SleepTimerProvider._();

final class SleepTimerProvider
    extends
        $FunctionalProvider<
          SleepTimerState?,
          SleepTimerState?,
          SleepTimerState?
        >
    with $Provider<SleepTimerState?> {
  SleepTimerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sleepTimerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sleepTimerHash();

  @$internal
  @override
  $ProviderElement<SleepTimerState?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SleepTimerState? create(Ref ref) {
    return sleepTimer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SleepTimerState? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SleepTimerState?>(value),
    );
  }
}

String _$sleepTimerHash() => r'61ee0a2b9b4691d33c6126c2b4a05a80b8e79cbd';

/// The subscriptions, sorted by title.

@ProviderFor(subscribedPodcasts)
final subscribedPodcastsProvider = SubscribedPodcastsProvider._();

/// The subscriptions, sorted by title.

final class SubscribedPodcastsProvider
    extends $FunctionalProvider<List<Podcast>, List<Podcast>, List<Podcast>>
    with $Provider<List<Podcast>> {
  /// The subscriptions, sorted by title.
  SubscribedPodcastsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'subscribedPodcastsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$subscribedPodcastsHash();

  @$internal
  @override
  $ProviderElement<List<Podcast>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  List<Podcast> create(Ref ref) {
    return subscribedPodcasts(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<Podcast> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<Podcast>>(value),
    );
  }
}

String _$subscribedPodcastsHash() =>
    r'3cbdac8861c2b65833e0bbae2f36299378c3ab2d';

/// The queue, in order.

@ProviderFor(upNext)
final upNextProvider = UpNextProvider._();

/// The queue, in order.

final class UpNextProvider
    extends
        $FunctionalProvider<
          List<PodcastEpisode>,
          List<PodcastEpisode>,
          List<PodcastEpisode>
        >
    with $Provider<List<PodcastEpisode>> {
  /// The queue, in order.
  UpNextProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'upNextProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$upNextHash();

  @$internal
  @override
  $ProviderElement<List<PodcastEpisode>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<PodcastEpisode> create(Ref ref) {
    return upNext(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<PodcastEpisode> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<PodcastEpisode>>(value),
    );
  }
}

String _$upNextHash() => r'5f93c493bf79014ecd9802961db43fc797f52577';

/// Episode lists hide the played episodes: one choice for every podcast,
/// kept across runs.

@ProviderFor(HidePlayed)
final hidePlayedProvider = HidePlayedProvider._();

/// Episode lists hide the played episodes: one choice for every podcast,
/// kept across runs.
final class HidePlayedProvider extends $NotifierProvider<HidePlayed, bool> {
  /// Episode lists hide the played episodes: one choice for every podcast,
  /// kept across runs.
  HidePlayedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'hidePlayedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$hidePlayedHash();

  @$internal
  @override
  HidePlayed create() => HidePlayed();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$hidePlayedHash() => r'2b5db188812ea67206ac5ed04bde440fc4cc27b4';

/// Episode lists hide the played episodes: one choice for every podcast,
/// kept across runs.

abstract class _$HidePlayed extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The guids of the finished episodes of [podcast], live. Only a different set
/// notifies: the page must not rebuild every 5 s while playing.

@ProviderFor(PlayedEpisodes)
final playedEpisodesProvider = PlayedEpisodesFamily._();

/// The guids of the finished episodes of [podcast], live. Only a different set
/// notifies: the page must not rebuild every 5 s while playing.
final class PlayedEpisodesProvider
    extends $NotifierProvider<PlayedEpisodes, Set<String>> {
  /// The guids of the finished episodes of [podcast], live. Only a different set
  /// notifies: the page must not rebuild every 5 s while playing.
  PlayedEpisodesProvider._({
    required PlayedEpisodesFamily super.from,
    required Podcast super.argument,
  }) : super(
         retry: null,
         name: r'playedEpisodesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$playedEpisodesHash();

  @override
  String toString() {
    return r'playedEpisodesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  PlayedEpisodes create() => PlayedEpisodes();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PlayedEpisodesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$playedEpisodesHash() => r'f1d912090e21a379ae9c605fe33b7c52991d5bd8';

/// The guids of the finished episodes of [podcast], live. Only a different set
/// notifies: the page must not rebuild every 5 s while playing.

final class PlayedEpisodesFamily extends $Family
    with
        $ClassFamilyOverride<
          PlayedEpisodes,
          Set<String>,
          Set<String>,
          Set<String>,
          Podcast
        > {
  PlayedEpisodesFamily._()
    : super(
        retry: null,
        name: r'playedEpisodesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The guids of the finished episodes of [podcast], live. Only a different set
  /// notifies: the page must not rebuild every 5 s while playing.

  PlayedEpisodesProvider call(Podcast podcast) =>
      PlayedEpisodesProvider._(argument: podcast, from: this);

  @override
  String toString() => r'playedEpisodesProvider';
}

/// The guids of the finished episodes of [podcast], live. Only a different set
/// notifies: the page must not rebuild every 5 s while playing.

abstract class _$PlayedEpisodes extends $Notifier<Set<String>> {
  late final _$args = ref.$arg as Podcast;
  Podcast get podcast => _$args;

  Set<String> build(Podcast podcast);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}
