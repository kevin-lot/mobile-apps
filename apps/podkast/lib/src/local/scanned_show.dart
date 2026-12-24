/// What a scan of the podcasts folder finds.
library;

import 'package:flutter/foundation.dart' show immutable;

import '../models/episode.dart';
import '../models/podcast.dart';

/// The files that a previous scan read.
extension type const KnownFiles._(Map<String, ScannedFile> _byPath) {
  KnownFiles(Iterable<ScannedFile> files)
    : this._({for (final file in files) file.path: file});

  const KnownFiles.none() : this._(const {});

  Iterable<ScannedFile> get files => _byPath.values;

  /// The same files, that the next scan reads again.
  KnownFiles get outdated =>
      KnownFiles([for (final file in files) file.outdated]);

  ScannedFile? operator [](String path) => _byPath[path];
}

/// The scanned folder doesn't exist (an unmounted card, say).
class LocalFolderMissing implements Exception {
  const LocalFolderMissing(this.path);

  final String path;

  @override
  String toString() => 'LocalFolderMissing: $path';
}

/// An audio file as scanned: its identity (path, size, modification time)
/// and what was read from it.
@immutable
class ScannedFile {
  const ScannedFile({
    required this.episode,
    required this.modified,
    required this.sizeInBytes,
    this.artist,
  });

  final String? artist;

  /// Its guid is the file path.
  final Episode episode;

  final DateTime modified;
  final int sizeInBytes;

  /// The same file, that the next scan reads again.
  ScannedFile get outdated => ScannedFile(
    artist: artist,
    episode: episode,
    modified: DateTime.fromMillisecondsSinceEpoch(0),
    sizeInBytes: sizeInBytes,
  );

  String get path => episode.guid;

  /// The file on disk is still the one that was read.
  bool isCurrent(int size, DateTime modified) =>
      size == sizeInBytes &&
      modified.millisecondsSinceEpoch == this.modified.millisecondsSinceEpoch;
}

/// A folder of the podcasts folder, as one show.
@immutable
class ScannedShow {
  const ScannedShow({
    required this.files,
    required this.podcast,
    this.filesRead = 0,
  });

  /// Newest first: by tag date, then by file name, last first.
  final List<ScannedFile> files;

  /// How many of [files] were read, being new or changed; the others came
  /// from what the scan was told it knew.
  final int filesRead;

  final Podcast podcast;

  List<Episode> get episodes => [for (final file in files) file.episode];
}
