import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../models/episode.dart';
import '../models/podcast.dart';
import 'folder_access.dart';
import 'id3_date.dart';
import 'mp3_duration.dart';
import 'scanned_show.dart';

export 'scanned_show.dart';

/// Audio formats the players handle (ExoPlayer and mpv), by extension.
const audioMimeTypes = {
  '.mp3': 'audio/mpeg',
  '.m4a': 'audio/mp4',
  '.m4b': 'audio/mp4',
  '.aac': 'audio/aac',
  '.ogg': 'audio/ogg',
  '.opus': 'audio/opus',
  '.flac': 'audio/flac',
  '.wav': 'audio/wav',
};

/// Title of the show grouping files placed directly in the root folder.
const looseFilesTitle = 'Local files';

/// Image files used as a show's cover, in order of preference.
const _coverNames = ['cover', 'folder', 'artwork', 'front'];

const _imageExtensions = ['.jpg', '.jpeg', '.png', '.webp'];

/// `2026-11-25 - Title`: how saved podcasts name their files (see
/// `PodcastArchive`), the date when tags have none.
final _datedName = RegExp(
  r'^(?<y>\d{4})-(?<m>\d{2})-(?<d>\d{2}) - (?<title>.+)$',
);

/// Compares strings with embedded numbers by value: `ep2` < `ep10`.
int compareNatural(String a, String b) {
  final chunk = RegExp(r'\d+|\D+');
  final ca = chunk.allMatches(a.toLowerCase()).map((m) => m[0]!).toList();
  final cb = chunk.allMatches(b.toLowerCase()).map((m) => m[0]!).toList();
  for (var i = 0; i < ca.length && i < cb.length; i++) {
    final na = BigInt.tryParse(ca[i]), nb = BigInt.tryParse(cb[i]);
    final result = na != null && nb != null
        ? na.compareTo(nb)
        : ca[i].compareTo(cb[i]);
    if (result != 0) return result;
  }
  return ca.length.compareTo(cb.length);
}

/// Where the cover of a saved podcast is kept: Android's `Podcasts/` takes
/// only audio. One file for each folder, under [coversPath].
File savedCoverFile(String coversPath, String folderPath) => File(
  '$coversPath/${sha1.convert(utf8.encode(_normalize(folderPath)))}.img',
);

List<ScannedShow> scanAllSync(
  String rootPath, {
  required String artworkCachePath,
  Map<String, Uri> folderCovers = const {},
  KnownFiles known = const {},
  String? savedCoversPath,
}) {
  final root = Directory(_normalize(rootPath));
  if (!root.existsSync()) throw LocalFolderMissing(root.path);
  final started = DateTime.now();

  ScannedShow scan(Directory dir, {bool isRoot = false}) => scanShowSync(
    dir,
    artworkCachePath: artworkCachePath,
    folderCovers: folderCovers,
    isRoot: isRoot,
    known: known,
    savedCoversPath: savedCoversPath,
  );
  final shows = [
    for (final entity in root.listSync(followLinks: false))
      if (entity is Directory && !_isHidden(entity)) scan(entity),
    scan(root, isRoot: true),
  ].where((show) => show.files.isNotEmpty).toList();

  shows.sort(
    (a, b) =>
        a.podcast.title.toLowerCase().compareTo(b.podcast.title.toLowerCase()),
  );
  _deleteUnusedCovers(artworkCachePath, shows, before: started);
  return shows;
}

/// [folderCovers] has the covers that only [FolderAccess] sees, by folder.
ScannedShow scanShowSync(
  Directory directory, {
  required String artworkCachePath,
  Map<String, Uri> folderCovers = const {},
  bool isRoot = false,
  KnownFiles known = const {},
  String? savedCoversPath,
}) {
  final dir = Directory(_normalize(directory.path));
  if (!dir.existsSync()) throw LocalFolderMissing(dir.path);

  // The root only holds loose files; its subfolders are shows of their own.
  final entries = dir.listSync(followLinks: false, recursive: !isRoot);
  final files = [
    for (final entity in entries)
      if (entity is File &&
          !_isHidden(entity) &&
          audioMimeTypes.containsKey(_extension(entity.path)))
        entity,
  ];

  var read = 0;
  final scanned = <ScannedFile>[];
  for (final file in files) {
    final stat = file.statSync();
    if (known[file.path] case final before?
        when before.isCurrent(stat.size, stat.modified)) {
      scanned.add(before);
      continue;
    }
    read++;
    scanned.add(_readFile(file, stat, artworkCachePath));
  }
  scanned.sort(_newestFirst);

  final podcast = Podcast(
    artworkUrl:
        folderCovers[dir.path] ??
        _folderCover(dir) ??
        _savedCover(savedCoversPath, dir.path) ??
        scanned.map((f) => f.episode.imageUrl).nonNulls.firstOrNull,
    author: _mostCommon(scanned.map((f) => f.artist)),
    feedUrl: Uri.directory(dir.path),
    title: isRoot ? looseFilesTitle : _basename(dir.path),
  );
  return ScannedShow(files: scanned, filesRead: read, podcast: podcast);
}

String _basename(String path) => _normalize(path).split('/').last;

/// The cover among the [images] of a folder, by file name.
Uri? _coverAmong(Map<String, Uri> images) {
  final byName = {
    for (final MapEntry(key: name, value: url) in images.entries)
      if (_imageExtensions.contains(_extension(name)))
        _withoutExtension(name).toLowerCase(): url,
  };
  for (final name in _coverNames) {
    if (byName[name] case final url?) return url;
  }
  return null;
}

DateTime? _dateOf(RegExpMatch? dated) {
  if (dated == null) return null;
  final [y, m, d] = [
    for (final g in ['y', 'm', 'd']) int.parse(dated.namedGroup(g)!),
  ];
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  return DateTime(y, m, d);
}

/// Deletes the extracted covers no file uses: the cache must not only grow.
/// Covers written since [before] stay: a show scan may have just written them.
void _deleteUnusedCovers(
  String cachePath,
  List<ScannedShow> shows, {
  required DateTime before,
}) {
  final folder = Directory(cachePath);
  if (!folder.existsSync()) return;
  final keep = {
    for (final show in shows)
      for (final url in [
        ?show.podcast.artworkUrl,
        for (final episode in show.episodes) ?episode.imageUrl,
      ])
        if (url.isScheme('file')) url.toFilePath(),
  };
  // A margin for file systems that keep the time in whole seconds.
  final limit = before.subtract(const Duration(seconds: 2));
  for (final entry in folder.listSync()) {
    if (entry is! File || keep.contains(entry.path)) continue;
    try {
      if (entry.statSync().modified.isAfter(limit)) continue;
      entry.deleteSync();
    } on FileSystemException {
      // Gone already, or not ours to delete: the next scan tries again.
    }
  }
}

/// MP3 durations are computed from the frame headers, which is exact where
/// `audio_metadata_reader` gets some CBR files wrong (see [mp3Duration]).
Duration? _duration(File file, AudioMetadata? tags) {
  if (_extension(file.path) == '.mp3') {
    if (mp3Duration(file) case final duration?) return duration;
  }
  return switch (tags?.duration) {
    final d? when d > Duration.zero => d,
    _ => null,
  };
}

Uri? _embeddedCover(
  AudioMetadata? tags,
  File file,
  FileStat stat,
  String cachePath,
) {
  final pictures = tags?.pictures ?? const <Picture>[];
  if (pictures.isEmpty) return null;
  final picture =
      pictures
          .where((p) => p.pictureType == PictureType.coverFront)
          .firstOrNull ??
      pictures.first;

  final extension = picture.mimetype.contains('png') ? 'png' : 'jpg';
  // Keyed by file identity, so an edited file gets a fresh cover.
  final key = sha1
      .convert(utf8.encode('${file.path}|${stat.size}|${stat.modified}'))
      .toString();
  final cached = File('$cachePath/$key.$extension');
  try {
    if (!cached.existsSync()) {
      cached.parent.createSync(recursive: true);
      cached.writeAsBytesSync(picture.bytes, flush: true);
    }
    return Uri.file(cached.path);
  } on FileSystemException {
    return null;
  }
}

String _extension(String path) {
  final name = _basename(path);
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot).toLowerCase();
}

Uri? _folderCover(Directory dir) {
  final List<FileSystemEntity> entries;
  try {
    entries = dir.listSync(followLinks: false);
  } on FileSystemException {
    return null;
  }
  return _coverAmong({
    for (final entity in entries)
      if (entity is File) _basename(entity.path): Uri.file(entity.path),
  });
}

bool _isHidden(FileSystemEntity entity) =>
    _basename(entity.path).startsWith('.');

String? _mostCommon(Iterable<String?> values) {
  final counts = <String, int>{};
  for (final value in values.nonNulls) {
    counts[value] = (counts[value] ?? 0) + 1;
  }
  if (counts.isEmpty) return null;
  return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

/// Dated episodes first (newest first), then by file name, last first, so
/// `ep10.mp3` comes before `ep9.mp3` like the newest-first feeds.
int _newestFirst(ScannedFile a, ScannedFile b) {
  final da = a.episode.publishedAt, db = b.episode.publishedAt;
  if (da != null && db != null && da != db) return db.compareTo(da);
  if ((da == null) != (db == null)) return da == null ? 1 : -1;
  return compareNatural(_basename(b.path), _basename(a.path));
}

String? _nonEmpty(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

String _normalize(String path) =>
    path.length > 1 && path.endsWith(Platform.pathSeparator)
    ? path.substring(0, path.length - 1)
    : path;

/// The date of an episode: of the tags, or of the file name ([named]) when the
/// tags have none, or a year only.
DateTime? _published(DateTime? tagged, DateTime? named) =>
    tagged == null || isYearOnly(tagged) ? named ?? tagged : tagged;

ScannedFile _readFile(File file, FileStat stat, String artworkCachePath) {
  AudioMetadata? tags;
  try {
    tags = readMetadata(file, getImage: true);
  } catch (_) {
    // Missing or malformed tags (parsers can throw any error on bad input):
    // the file is still playable, so fall back to its name.
  }

  final name = _withoutExtension(_basename(file.path));
  final dated = _datedName.firstMatch(name);
  return ScannedFile(
    artist: _nonEmpty(tags?.albumArtist) ?? _nonEmpty(tags?.artist),
    episode: Episode(
      audioUrl: Uri.file(file.path),
      duration: _duration(file, tags),
      guid: file.path,
      imageUrl: _embeddedCover(tags, file, stat, artworkCachePath),
      mimeType: audioMimeTypes[_extension(file.path)],
      publishedAt: _published(_tagDate(file, tags), _dateOf(dated)),
      sizeInBytes: stat.size,
      title: _nonEmpty(tags?.title) ?? dated?.namedGroup('title') ?? name,
    ),
    modified: stat.modified,
    sizeInBytes: stat.size,
  );
}

Uri? _savedCover(String? coversPath, String folderPath) {
  if (coversPath == null) return null;
  final file = savedCoverFile(coversPath, folderPath);
  return file.existsSync() ? Uri.file(file.path) : null;
}

/// The date in the tags. `audio_metadata_reader` gives the year 0 when an MP3
/// file has none.
DateTime? _tagDate(File file, AudioMetadata? tags) {
  if (_extension(file.path) == '.mp3') {
    if (id3Date(file) case final date?) return date;
  }
  return switch (tags?.year) {
    final date? when date.year > 0 => date,
    _ => null,
  };
}

String _withoutExtension(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? name : name.substring(0, dot);
}

/// Turns a folder of audio files into podcasts and episodes. Layout and
/// rules: design/podkast/feature/device-folder.md.
class LocalScanner {
  const LocalScanner({
    required this.artworkCachePath,
    this.savedCoversPath,
    this._folder,
  });

  /// Where embedded cover images are extracted so they can be displayed.
  final String artworkCachePath;

  /// Where covers of saved podcasts are kept when their folder refuses
  /// images (see [savedCoverFile]).
  final String? savedCoversPath;

  /// Null: only the images that a plain path shows.
  final FolderAccess? _folder;

  /// Scans every show under [rootPath], sorted by title. Runs in a background
  /// isolate, because tag parsing reads files.
  Future<List<ScannedShow>> scanAll(
    String rootPath, {
    KnownFiles known = const {},
  }) async {
    final (cache, covers) = (artworkCachePath, savedCoversPath);
    final folderCovers = await _coversOf(rootPath, subfolders: true);
    return Isolate.run(
      () => scanAllSync(
        rootPath,
        artworkCachePath: cache,
        folderCovers: folderCovers,
        known: known,
        savedCoversPath: covers,
      ),
    );
  }

  /// Scans the single show stored in [showPath] under [rootPath].
  Future<ScannedShow> scanShow(
    String rootPath,
    String showPath, {
    KnownFiles known = const {},
  }) async {
    final (cache, covers) = (artworkCachePath, savedCoversPath);
    final folderCovers = await _coversOf(showPath, subfolders: false);
    return Isolate.run(
      () => scanShowSync(
        Directory(showPath),
        artworkCachePath: cache,
        folderCovers: folderCovers,
        isRoot: _normalize(showPath) == _normalize(rootPath),
        known: known,
        savedCoversPath: covers,
      ),
    );
  }

  /// The cover of each folder. Here, not in the isolate: it has no channel to
  /// Android.
  Future<Map<String, Uri>> _coversOf(
    String path, {
    required bool subfolders,
  }) async {
    final List<FolderImage> images;
    try {
      images =
          await _folder?.images(_normalize(path), subfolders: subfolders) ??
          const [];
    } on Exception catch (e) {
      debugPrint('Images of $path not read: $e');
      return const {};
    }
    final byFolder = <String, Map<String, Uri>>{};
    for (final (:folder, :name, :url) in images) {
      (byFolder[folder] ??= {})[name] = url;
    }
    return {
      for (final MapEntry(key: folder, value: found) in byFolder.entries)
        folder: ?_coverAmong(found),
    };
  }
}
