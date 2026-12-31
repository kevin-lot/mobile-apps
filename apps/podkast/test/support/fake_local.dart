/// The podcasts of the device, without files.
library;

import 'dart:async';

import 'dart:io';

import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/artworks.dart';
import 'package:podkast/src/local/folder_failure.dart';
import 'package:podkast/src/local/local_library.dart';
import 'package:podkast/src/local/local_scanner.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/playback/listening_history.dart';
import 'package:shared_result/result.dart';

import 'fake_folder.dart';

/// Returns canned shows instead of reading the disk.
class FakeScanner extends LocalScanner {
  FakeScanner({
    this.missing = const {},
    this.shows = const [],
  }) : super(
         artworkCache: Directory('/unused'),
         folder: FakeFolderAccess(),
       );

  final scanned = <RootFolder>[];

  /// The files each scan was told it knew, by path.
  final knownSeen = <KnownFiles>[];

  /// The files of every scan, size and modification time aside: [shows]'
  /// episodes, all unchanged since 1 January 2026 unless set here.
  final modified = <EpisodeId, DateTime>{};

  /// The feed that `.podkast.json` names, by folder URL.
  Map<FolderUrl, FeedUrl> links = {};

  /// The paths of the folders that don't exist.
  Set<String> missing;

  /// What a scan of the folder gives before its end.
  PodcastFeed? part;

  List<PodcastFeed> shows;

  /// What each scan waits for, with its files already read.
  Future<void>? slow;

  @override
  Future<Result<List<ScannedShow>, FolderFailure>> scanAll(
    RootFolder root, {
    KnownFiles known = const KnownFiles.none(),
    Future<void> Function(Map<FolderUrl, FeedUrl> links)? onLinks,
    Future<void> Function(ScannedShow show)? onPart,
  }) async {
    scanned.add(root);
    knownSeen.add(known);
    if (missing.contains(root.value)) return Err(FolderMissing(root.value));
    await onLinks?.call(links);
    final folder = FolderUrl.ofRoot(root);
    final found = [
      for (final show in shows)
        if (folder.holds(show.podcast.feedUrl.value)) _scanned(show, known),
    ];
    if (part case final show?) await onPart?.call(_scanned(show, known));
    await slow;
    return Ok(found);
  }

  @override
  Future<Result<ScannedShow, FolderFailure>> scanShow(
    RootFolder root,
    ShowFolder show, {
    KnownFiles known = const KnownFiles.none(),
  }) async {
    knownSeen.add(known);
    if (missing.contains(show.value)) return Err(FolderMissing(show.value));
    final feed = shows.firstWhere((feed) => feed.podcast.feedUrl == FolderUrl.ofShow(show).feed);
    final found = _scanned(feed, known);
    await slow;
    return Ok(found);
  }

  ScannedShow _scanned(
    PodcastFeed show,
    KnownFiles known,
  ) {
    var read = 0;
    final files = [
      for (final episode in show.episodes)
        ScannedFile(
          episode: episode,
          modified: modified[episode.guid] ?? DateTime(2026),
          sizeInBytes: episode.sizeInBytes ?? ByteSize.zero,
        ),
    ];
    final result = [
      for (final file in files)
        switch (known[file.path]) {
          final before? when before.isCurrent(file.sizeInBytes, file.modified) => before,
          _ => () {
            read++;
            return file;
          }(),
        },
    ];
    return ScannedShow(
      files: result,
      filesRead: read,
      podcast: show.podcast,
    );
  }
}

class MemoryFolderPreference implements FolderPreference {
  MemoryFolderPreference([this.folder]);

  RootFolder? folder;

  @override
  Future<RootFolder?> load() async {
    return folder;
  }

  @override
  Future<void> save(RootFolder? folder) async {
    this.folder = folder;
  }
}

LocalLibrary fakeLibrary({
  required AppDatabase db,
  Artworks? artworks,
  DateTime Function()? clock,
  MemoryFolderPreference? folder,
  FakeFolderAccess? folderAccess,
  ListeningHistory? history,
  Future<void> Function(Set<AudioUrl> audioUrls)? onFilesGone,
  LocalScanner? scanner,
}) {
  return LocalLibrary(
    artworks: artworks,
    clock: clock,
    db: db,
    folderAccess: folderAccess ?? FakeFolderAccess(),
    folderPreference: folder ?? MemoryFolderPreference(RootFolder('/music/Podcasts')),
    history: history,
    onFilesGone: onFilesGone,
    scanner: scanner ?? FakeScanner(),
  );
}
