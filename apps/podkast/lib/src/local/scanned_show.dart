/// What a scan of the podcasts folder finds.
library;

import 'package:flutter/foundation.dart' show immutable;

import '../models/byte_size.dart';
import '../models/episode.dart';
import '../models/paths.dart';
import '../models/podcast.dart';

/// The files that a previous scan read.
extension type const KnownFiles._(Map<FilePath, ScannedFile> _byPath) {
  KnownFiles(Iterable<ScannedFile> files) : this._({for (final file in files) file.path: file});

  const KnownFiles.none() : this._(const {});

  Iterable<ScannedFile> get files {
    return _byPath.values;
  }

  /// The same files, that the next scan reads again.
  KnownFiles get outdated {
    return KnownFiles([for (final file in files) file.outdated]);
  }

  ScannedFile? operator [](FilePath path) {
    return _byPath[path];
  }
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
  final ByteSize sizeInBytes;

  /// The same file, that the next scan reads again.
  ScannedFile get outdated {
    return ScannedFile(
      artist: artist,
      episode: episode,
      modified: DateTime.fromMillisecondsSinceEpoch(0),
      sizeInBytes: sizeInBytes,
    );
  }

  FilePath get path {
    return FilePath(episode.guid.value);
  }

  /// The file on disk is still the one that was read.
  bool isCurrent(
    ByteSize size,
    DateTime modified,
  ) {
    return size == sizeInBytes && modified.millisecondsSinceEpoch == this.modified.millisecondsSinceEpoch;
  }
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

  List<Episode> get episodes {
    return [for (final file in files) file.episode];
  }
}
