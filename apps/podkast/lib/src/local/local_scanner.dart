import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_result/result.dart';

import '../models/addresses.dart';
import '../models/episode.dart';
import '../models/ids.dart';
import '../models/podcast.dart';
import 'folder_access.dart';
import 'folder_failure.dart';
import 'folder_names.dart' show linkFileName, linkedFeed;
import 'id3_date.dart';
import 'mp3_duration.dart';
import 'opened_file.dart';
import 'scanned_show.dart';

export 'scanned_show.dart';

/// The audio formats that ExoPlayer plays, by extension.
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

/// `2026-11-25 - Title`: how downloads name their files. The date
/// when tags have none.
final _datedName = RegExp(
  r'^(?<y>\d{4})-(?<m>\d{2})-(?<d>\d{2}) - (?<title>.+)$',
);

/// Turns a folder of audio files into podcasts and episodes. Layout and
/// rules: design/podkast/feature/device-folder.md.
class LocalScanner {
  const LocalScanner({
    required this.artworkCachePath,
    required this._folder,
    this.batch = 20,
    this.savedCoversPath,
  });

  /// Where embedded cover images are extracted so they can be displayed.
  final String artworkCachePath;

  /// How many files are read before [scanAll] gives what it has.
  final int batch;

  /// Where covers of saved podcasts are kept when their folder refuses
  /// images (see [savedCoverFile]).
  final String? savedCoversPath;

  final FolderAccess _folder;

  /// Scans every show under [rootPath], by title; [onLinks] has the links.
  /// [onPart] has a show after each [batch]: Android can stop the app.
  Future<Result<List<ScannedShow>, FolderFailure>> scanAll(
    String rootPath, {
    KnownFiles known = const KnownFiles.none(),
    Future<void> Function(Map<FolderUrl, FeedUrl> links)? onLinks,
    Future<void> Function(ScannedShow show)? onPart,
  }) async {
    final root = _normalize(rootPath);
    final started = DateTime.now();
    final List<FolderFile> files;
    switch (await _folder.files(root, root, recursive: true)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        files = value;
    }
    await onLinks?.call(await _links(root, files));
    final byShow = <String, List<FolderFile>>{};
    for (final file in files) {
      final inside = file.path.substring(root.length + 1).split('/');
      if (inside.length > 1 && _isHidden(inside.first)) continue;
      (byShow[showPathOf(root, file.path)] ??= []).add(file);
    }
    final shows = <ScannedShow>[];
    for (final MapEntry(key: path, value: files) in byShow.entries) {
      if (!files.any(_isAudio)) continue;
      switch (await _scan(root, path, files, known: known, onPart: onPart)) {
        case Err(:final failure):
          return Err(failure);
        case Ok(value: final show):
          shows.add(show);
      }
    }
    shows.sort(
      (a, b) => a.podcast.title.toLowerCase().compareTo(
        b.podcast.title.toLowerCase(),
      ),
    );
    final cache = artworkCachePath;
    await Isolate.run(() => _deleteUnusedCovers(cache, shows, before: started));
    return Ok(shows);
  }

  /// Scans the single show stored in [showPath] under [rootPath].
  Future<Result<ScannedShow, FolderFailure>> scanShow(
    String rootPath,
    String showPath, {
    KnownFiles known = const KnownFiles.none(),
  }) async {
    final (root, path) = (_normalize(rootPath), _normalize(showPath));
    final files = await _folder.files(root, path, recursive: path != root);
    return switch (files) {
      Err(:final failure) => Err(failure),
      Ok(:final value) => await _scan(root, path, value, known: known),
    };
  }

  /// The cover among the images directly in the folder at [path].
  ArtworkUrl? _folderCover(String root, String path, List<FolderFile> files) {
    final images = {
      for (final file in files)
        if (_parent(file.path) == path &&
            _imageExtensions.contains(_extension(file.path)))
          _withoutExtension(_basename(file.path)).toLowerCase(): file.path,
    };
    for (final name in _coverNames) {
      if (images[name] case final image?) {
        return _folder.imageUrlOf(root, image);
      }
    }
    return null;
  }

  /// The feed that `.podkast.json` names in each folder of the root. A file
  /// that does not read is no link: the folder is a show of its own.
  Future<Map<FolderUrl, FeedUrl>> _links(
    String root,
    List<FolderFile> files,
  ) async {
    final links = <FolderUrl, FeedUrl>{};
    for (final file in files) {
      final folder = _parent(file.path);
      if (_basename(file.path) != linkFileName || folder == root) continue;
      if (showPathOf(root, file.path) != folder) continue;
      switch (await _folder.read(root, file.path)) {
        case Err(:final failure):
          debugPrint('No link in ${file.path}: $failure');
        case Ok(value: final link):
          if (linkedFeed(link) case final feed?) {
            links[FolderUrl.ofPath(folder)] = feed;
          }
      }
    }
    return links;
  }

  /// Reads the tags in another isolate, because it takes time. The files are
  /// opened here: only this isolate can ask Android.
  Future<Result<List<ScannedFile?>, FolderFailure>> _read(
    String root,
    List<FolderFile> files,
  ) async {
    final opened = await _folder.open([
      for (final file in files) _folder.audioUrlOf(root, file.path),
    ]);
    final cache = artworkCachePath;
    return switch (opened) {
      Err(:final failure) => Err(failure),
      Ok(value: final opened) => Ok(
        await Isolate.run(() {
          try {
            return [
              for (final (i, file) in files.indexed)
                switch (opened[i]) {
                  final audio? => _readFile(file, audio, cache),
                  null => null,
                },
            ];
          } finally {
            closeOpened(opened);
          }
        }),
      ),
    };
  }

  Future<Result<ScannedShow, FolderFailure>> _scan(
    String root,
    String path,
    List<FolderFile> files, {
    required KnownFiles known,
    Future<void> Function(ScannedShow show)? onPart,
  }) async {
    final cover =
        _folderCover(root, path, files) ?? _savedCover(savedCoversPath, path);
    final scanned = <String, ScannedFile>{};
    final changed = <FolderFile>[];
    for (final file in files.where(_isAudio)) {
      final before = known[file.path];
      // A changed file keeps its old tags in the parts.
      if (before != null) scanned[file.path] = before;
      if (before?.isCurrent(file.sizeInBytes, file.modified) ?? false) continue;
      changed.add(file);
    }
    // The parts keep them: only the end of the scan tells that they are gone.
    final present = {for (final file in files) file.path};
    final gone = [
      for (final file in known.files)
        if (showPathOf(root, file.path) == path && !present.contains(file.path))
          file,
    ];
    ScannedShow show({List<ScannedFile> and = const []}) => _showOf(
      path,
      [...scanned.values, ...and],
      cover: cover,
      filesRead: changed.length,
      isRoot: path == root,
    );

    for (var start = 0; start < changed.length; start += batch) {
      final end = min(start + batch, changed.length);
      final files = changed.sublist(start, end);
      switch (await _read(root, files)) {
        case Err(:final failure):
          return Err(failure);
        case Ok(value: final reads):
          for (final (i, read) in reads.indexed) {
            final path = files[i].path;
            scanned[path] = read ?? scanned[path] ?? _unread(files[i]);
          }
      }
      if (end < changed.length) await onPart?.call(show(and: gone));
    }
    return Ok(show());
  }
}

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

/// Where the cover of a saved podcast is kept when its folder refuses images.
/// One file for each folder, under [coversPath].
File savedCoverFile(String coversPath, String folderPath) => File(
  '$coversPath/${sha1.convert(utf8.encode(_normalize(folderPath)))}.img',
);

/// The folder of the show that has [file]. The root only holds loose files; its
/// subfolders are shows.
String showPathOf(String root, String file) {
  final inside = file.substring(root.length + 1).split('/');
  return inside.length == 1 ? root : '$root/${inside.first}';
}

String _basename(String path) => _normalize(path).split('/').last;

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
        if (!url.isInFolder && url.isOnDevice) url.value.toFilePath(),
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

ArtworkUrl? _embeddedCover(
  AudioMetadata? tags,
  FolderFile file,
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
      .convert(utf8.encode('${file.path}|${file.sizeInBytes}|${file.modified}'))
      .toString();
  final cached = File('$cachePath/$key.$extension');
  try {
    if (!cached.existsSync()) {
      cached.parent.createSync(recursive: true);
      cached.writeAsBytesSync(picture.bytes, flush: true);
    }
    return ArtworkUrl(cached.uri);
  } on FileSystemException {
    return null;
  }
}

String _extension(String path) {
  final name = _basename(path);
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot).toLowerCase();
}

bool _isAudio(FolderFile file) =>
    !_isHidden(file.path) && audioMimeTypes.containsKey(_extension(file.path));

bool _isHidden(String path) => _basename(path).startsWith('.');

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

String _normalize(String path) => path.length > 1 && path.endsWith('/')
    ? path.substring(0, path.length - 1)
    : path;

String _parent(String path) => path.substring(0, path.lastIndexOf('/'));

/// The date of an episode: of the tags, or of the file name ([named]) when the
/// tags have none, or a year only.
DateTime? _published(DateTime? tagged, DateTime? named) =>
    tagged == null || isYearOnly(tagged) ? named ?? tagged : tagged;

/// What the tags of [file] say, read from [opened].
ScannedFile _readFile(FolderFile file, File opened, String artworkCachePath) {
  AudioMetadata? tags;
  try {
    tags = readMetadata(opened, getImage: true);
    // The parsers throw any error on malformed tags, also a RangeError. The
    // file is still playable, with its name.
    // ignore: hardening/catch_only_exception
  } catch (_) {
    tags = null;
  }

  final name = _withoutExtension(_basename(file.path));
  final dated = _datedName.firstMatch(name);
  return ScannedFile(
    artist: _nonEmpty(tags?.albumArtist) ?? _nonEmpty(tags?.artist),
    episode: Episode(
      audioUrl: AudioUrl(Uri.file(file.path)),
      duration: _duration(opened, tags),
      guid: EpisodeId(file.path),
      imageUrl: _embeddedCover(tags, file, artworkCachePath),
      mimeType: audioMimeTypes[_extension(file.path)],
      publishedAt: _published(_tagDate(opened, tags), _dateOf(dated)),
      sizeInBytes: file.sizeInBytes,
      title: _nonEmpty(tags?.title) ?? dated?.namedGroup('title') ?? name,
    ),
    modified: file.modified,
    sizeInBytes: file.sizeInBytes,
  );
}

ArtworkUrl? _savedCover(String? coversPath, String folderPath) {
  if (coversPath == null) return null;
  final file = savedCoverFile(coversPath, folderPath);
  return file.existsSync() ? ArtworkUrl(file.uri) : null;
}

ScannedShow _showOf(
  String path,
  List<ScannedFile> files, {
  required ArtworkUrl? cover,
  required int filesRead,
  required bool isRoot,
}) {
  files.sort(_newestFirst);
  return ScannedShow(
    files: files,
    filesRead: filesRead,
    podcast: Podcast(
      artworkUrl:
          cover ?? files.map((f) => f.episode.imageUrl).nonNulls.firstOrNull,
      author: _mostCommon(files.map((f) => f.artist)),
      feedUrl: FolderUrl.ofPath(path).feed,
      title: isRoot ? looseFilesTitle : _basename(path),
    ),
  );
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

/// A file that did not open: its name only. The old date makes the next scan
/// read it.
ScannedFile _unread(FolderFile file) => ScannedFile(
  episode: Episode(
    audioUrl: AudioUrl(Uri.file(file.path)),
    guid: EpisodeId(file.path),
    mimeType: audioMimeTypes[_extension(file.path)],
    sizeInBytes: file.sizeInBytes,
    title: _withoutExtension(_basename(file.path)),
  ),
  modified: DateTime.fromMillisecondsSinceEpoch(0),
  sizeInBytes: file.sizeInBytes,
);

String _withoutExtension(String name) {
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? name : name.substring(0, dot);
}
