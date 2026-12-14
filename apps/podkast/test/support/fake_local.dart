/// The podcasts folder on the device, without files or permissions.
library;

import 'dart:async';

import 'package:podkast/src/data/rss_feed.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/artworks.dart';
import 'package:podkast/src/local/local_library.dart';
import 'package:podkast/src/local/local_scanner.dart';
import 'package:podkast/src/playback/listening_history.dart';

LocalLibrary fakeLibrary({
  required AppDatabase db,
  Artworks? artworks,
  DateTime Function()? clock,
  MemoryFolderPreference? folder,
  ListeningHistory? history,
  Future<void> Function(Set<Uri> audioUrls)? onFilesGone,
  FakePermission? permission,
  FakeScanner? scanner,
}) => LocalLibrary(
  artworks: artworks,
  clock: clock,
  db: db,
  defaultFolder: () => '/music/Podcasts',
  folderPreference: folder ?? MemoryFolderPreference(),
  history: history,
  onFilesGone: onFilesGone,
  permission: permission ?? FakePermission(LocalAccess.granted),
  scanner: scanner ?? FakeScanner(),
);

class FakePermission implements AudioFilesPermission {
  FakePermission(this.status, {this.onRequest = LocalAccess.granted});

  var requests = 0;
  var settingsOpened = 0;

  /// What the user answers to the system dialog.
  LocalAccess onRequest;

  LocalAccess status;

  @override
  Future<LocalAccess> check() async => status;

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<LocalAccess> request() async {
    requests++;
    return status = onRequest;
  }
}

/// Returns canned shows instead of reading the disk.
class FakeScanner extends LocalScanner {
  FakeScanner({this.missing = const {}, this.shows = const []})
    : super(artworkCachePath: '/unused');

  final scanned = <String>[];

  /// The files each scan was told it knew, by path.
  final knownSeen = <KnownFiles>[];

  /// The files of every scan, size and modification time aside: [shows]'
  /// episodes, all unchanged since 1 January 2026 unless set here.
  final modified = <String, DateTime>{};

  /// Folders that don't exist.
  Set<String> missing;

  List<PodcastFeed> shows;

  /// What each scan waits for, with its files already read.
  Future<void>? slow;

  @override
  Future<List<ScannedShow>> scanAll(
    String rootPath, {
    KnownFiles known = const {},
  }) async {
    scanned.add(rootPath);
    knownSeen.add(known);
    if (missing.contains(rootPath)) throw LocalFolderMissing(rootPath);
    final prefix = Uri.directory(rootPath).toString();
    final found = [
      for (final show in shows)
        if (show.podcast.feedUrl.toString().startsWith(prefix))
          _scanned(show, known),
    ];
    await slow;
    return found;
  }

  @override
  Future<ScannedShow> scanShow(
    String rootPath,
    String showPath, {
    KnownFiles known = const {},
  }) async {
    knownSeen.add(known);
    if (missing.contains(showPath)) throw LocalFolderMissing(showPath);
    final show = shows.firstWhere(
      (show) => show.podcast.feedUrl == Uri.directory(showPath),
    );
    final found = _scanned(show, known);
    await slow;
    return found;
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
  Future<void> save(String path) async => this.path = path;
}
