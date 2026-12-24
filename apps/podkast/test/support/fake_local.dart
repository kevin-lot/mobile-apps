/// The podcasts of the device, without files.
library;

import 'dart:async';

import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/artworks.dart';
import 'package:podkast/src/local/folder_failure.dart';
import 'package:podkast/src/local/local_library.dart';
import 'package:podkast/src/local/local_scanner.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/playback/listening_history.dart';
import 'package:shared_result/result.dart';

import 'fake_folder.dart';

/// Returns canned shows instead of reading the disk.
class FakeScanner extends LocalScanner {
  FakeScanner({this.missing = const {}, this.shows = const []})
    : super(artworkCachePath: '/unused', folder: FakeFolderAccess());

  final scanned = <String>[];

  /// The files each scan was told it knew, by path.
  final knownSeen = <KnownFiles>[];

  /// The files of every scan, size and modification time aside: [shows]'
  /// episodes, all unchanged since 1 January 2026 unless set here.
  final modified = <String, DateTime>{};

  /// The feed that `.podkast.json` names, by folder URL.
  Map<FolderUrl, FeedUrl> links = {};

  /// Folders that don't exist.
  Set<String> missing;

  /// What a scan of the folder gives before its end.
  PodcastFeed? part;

  List<PodcastFeed> shows;

  /// What each scan waits for, with its files already read.
  Future<void>? slow;

  @override
  Future<Result<List<ScannedShow>, FolderFailure>> scanAll(
    String rootPath, {
    KnownFiles known = const KnownFiles.none(),
    Future<void> Function(Map<FolderUrl, FeedUrl> links)? onLinks,
    Future<void> Function(ScannedShow show)? onPart,
  }) async {
    scanned.add(rootPath);
    knownSeen.add(known);
    if (missing.contains(rootPath)) return Err(FolderMissing(rootPath));
    await onLinks?.call(links);
    final prefix = Uri.directory(rootPath).toString();
    final found = [
      for (final show in shows)
        if (show.podcast.feedUrl.toString().startsWith(prefix))
          _scanned(show, known),
    ];
    if (part case final show?) await onPart?.call(_scanned(show, known));
    await slow;
    return Ok(found);
  }

  @override
  Future<Result<ScannedShow, FolderFailure>> scanShow(
    String rootPath,
    String showPath, {
    KnownFiles known = const KnownFiles.none(),
  }) async {
    knownSeen.add(known);
    if (missing.contains(showPath)) return Err(FolderMissing(showPath));
    final show = shows.firstWhere(
      (show) => show.podcast.feedUrl == Uri.directory(showPath),
    );
    final found = _scanned(show, known);
    await slow;
    return Ok(found);
  }

  ScannedShow _scanned(PodcastFeed show, KnownFiles known) {
    var read = 0;
    final files = [
      for (final episode in show.episodes)
        ScannedFile(
          episode: episode,
          modified: modified[episode.guid] ?? DateTime(2026),
          sizeInBytes: episode.sizeInBytes ?? 0,
        ),
    ];
    final result = [
      for (final file in files)
        switch (known[file.path]) {
          final before?
              when before.isCurrent(file.sizeInBytes, file.modified) =>
            before,
          _ => () {
            read++;
            return file;
          }(),
        },
    ];
    return ScannedShow(files: result, filesRead: read, podcast: show.podcast);
  }
}

class MemoryFolderPreference implements FolderPreference {
  MemoryFolderPreference([this.path]);

  String? path;

  @override
  Future<String?> load() async => path;

  @override
  Future<void> save(String? path) async => this.path = path;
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
}) => LocalLibrary(
  artworks: artworks,
  clock: clock,
  db: db,
  folderAccess: folderAccess ?? FakeFolderAccess(),
  folderPreference: folder ?? MemoryFolderPreference('/music/Podcasts'),
  history: history,
  onFilesGone: onFilesGone,
  scanner: scanner ?? FakeScanner(),
);
