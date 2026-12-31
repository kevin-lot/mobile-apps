/// Where a download goes in the podcasts folder: see [PodcastFolders].
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

import '../data/podcast_index_client.dart' show PodcastIndexClient;
import '../data/size_limits.dart';
import '../data/source_failure.dart';
import '../models/addresses.dart';
import '../models/paths.dart';
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import '../shared_run.dart';
import 'folder_access.dart';
import 'folder_failure.dart';
import 'folder_names.dart';
import 'local_library.dart';
import 'local_scanner.dart' show savedCoverFile;

/// The most `<title> (n)` folders tried before a download fails.
const _maxFolders = 100;

/// An older part file is a leftover: a copy in progress keeps writing to it.
const _partStaleAfter = Duration(minutes: 5);

/// Copies a download into the folder of its podcast, made with its link when
/// new: design/podkast/feature/downloads-in-folder.md.
class PodcastFolders {
  PodcastFolders({
    required this._coversDirectory,
    required this._folder,
    required this._httpClient,
    required this._library,
    required this._tempDirectory,
  });

  /// The folders whose cover a download saved or saves: once for each run.
  final _covers = <ShowFolder>{};

  /// The folder of each podcast being found: two downloads make one folder.
  final _finding = SharedRuns<FeedUrl, Result<ShowFolder, FolderFailure>>();

  /// Where a cover goes when the folder refuses images: see `savedCoverFile`.
  final Directory _coversDirectory;

  final FolderAccess _folder;
  final http.Client _httpClient;
  final LocalLibrary _library;
  final Directory _tempDirectory;

  static String _hash(String text) {
    return sha1.convert(utf8.encode(text)).toString();
  }

  /// The folder of [podcast] in [root]: the one linked to its feed, or a new
  /// one, `<title>`, then `<title> (2)` when another folder has this name.
  Future<Result<ShowFolder, FolderFailure>> folderFor(
    RootFolder root,
    Podcast podcast,
  ) {
    return _finding.run(
      podcast.feedUrl,
      () => _find(root, podcast),
    );
  }

  /// Copies the downloaded [source] of [item] into the folder [root], in place
  /// of a file of the same name. Returns the path of the file.
  Future<Result<FilePath, FolderFailure>> save(
    RootFolder root,
    PodcastEpisode item,
    File source,
  ) async {
    return switch (await folderFor(root, item.podcast)) {
      Err(:final failure) => Err(failure),
      Ok(value: final folder) => await _saveIn(
        folder: folder,
        item: item,
        root: root,
        source: source,
      ),
    };
  }

  /// Deletes the hidden copies among [files] that a killed download left. A
  /// file that it cannot delete stays.
  Future<void> _deleteParts(
    RootFolder root,
    List<FolderFile> files,
  ) async {
    final staleBefore = DateTime.now().subtract(_partStaleAfter);
    for (final file in files) {
      if (!isPartName(file.path.name)) continue;
      if (file.modified.isAfter(staleBefore)) continue;
      if (await _folder.delete(root, file.path) case Err(:final failure)) {
        debugPrint('Part file not deleted: $failure');
      }
    }
  }

  /// The image of [artwork], from its server.
  Future<Result<Uint8List, SourceFailure>> _fetchCover(ArtworkUrl artwork) async {
    final request = http.Request('GET', artwork.value)..headers['User-Agent'] = PodcastIndexClient.userAgent;
    switch (await openedOf(_httpClient.send(request))) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final response) when response.isWebPage:
        await response.stream.listen(null).cancel();
        return const Err(
          UnreadableAnswer(
            'A web page, not an image',
          ),
        );
      case Ok(value: final response):
        final image = await answerOf(response.bytesUpTo(maxCoverBytes.value));
        return image.mapFailure(AnswerNotRead.new);
    }
  }

  Future<Result<ShowFolder, FolderFailure>> _find(
    RootFolder root,
    Podcast podcast,
  ) async {
    final feed = podcast.feedUrl;
    if (_library.folderOf(feed) case final linked?) {
      if (await _linkOf(root, linked.show) == feed) return Ok(linked.show);
    }
    for (var n = 1; n <= _maxFolders; n++) {
      final show = root.show(podcastFolderName(podcast.title, n));
      switch (await _folder.files(root, show, recursive: false)) {
        case Err(failure: FolderMissing()):
          final link = await _writeLink(root, show, podcast);
          return link.map((_) => show);
        case Err(:final failure):
          return Err(failure);
        case Ok(value: final files):
          final hasLink = files.any((f) => f.path.name.key == linkFileName.key);
          if (hasLink && await _linkOf(root, show) == feed) {
            await _library.addLink(show, feed);
            return Ok(show);
          }
      }
    }
    return Err(NoFreeFolder(podcast.title));
  }

  /// The feed that `.podkast.json` names in the folder of [show], if any.
  Future<FeedUrl?> _linkOf(
    RootFolder root,
    ShowFolder show,
  ) async {
    return switch (await _folder.read(root, show.file(linkFileName))) {
      Err() => null,
      Ok(value: final link) => linkedFeed(link),
    };
  }

  /// `cover.jpg` (or `.png`, `.webp`), unless the folder has one; in the app
  /// when the folder refuses it. A failure is fine: file covers show.
  Future<void> _saveCover({
    required List<FolderFile> files,
    required ShowFolder folder,
    required Podcast podcast,
    required RootFolder root,
  }) async {
    final artwork = podcast.artworkUrl;
    if (artwork == null) return;
    final hasCover = files.any((f) => f.path.name.key.value.startsWith('cover.'));
    final inApp = savedCoverFile(_coversDirectory, folder);
    if (hasCover || inApp.existsSync() || !_covers.add(folder)) return;
    final extension = switch (extensionOf(artwork.value.path)) {
      '.png' => '.png',
      '.webp' => '.webp',
      _ => '.jpg',
    };
    final temp = File('${_tempDirectory.path}/cover-${_hash(folder.value)}.tmp');
    switch (await _fetchCover(artwork)) {
      case Err(:final failure):
        debugPrint('Cover of ${podcast.title} not read: $failure');
      case Ok(value: final bytes):
        final path = folder.file(FileName('cover$extension'));
        await _storeCover(
          bytes: bytes,
          inApp: inApp,
          path: path,
          root: root,
          temp: temp,
        );
    }
  }

  /// Copies [source] of [item] into its [folder].
  Future<Result<FilePath, FolderFailure>> _saveIn({
    required ShowFolder folder,
    required PodcastEpisode item,
    required RootFolder root,
    required File source,
  }) async {
    final path = folder.file(episodeFileName(item.episode));
    final List<FolderFile> files;
    switch (await _folder.files(root, folder, recursive: false)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        files = value;
    }
    await _deleteParts(root, files);
    for (final file in files) {
      if (file.path.name.key != path.name.key) continue;
      if (await _folder.delete(root, file.path) case Err(:final failure)) {
        return Err(failure);
      }
    }
    final saved = await _folder.save(
      source,
      path,
      part: partName(source, path),
      root: root,
    );
    if (saved case Err(:final failure)) return Err(failure);
    await _saveCover(
      files: files,
      folder: folder,
      podcast: item.podcast,
      root: root,
    );
    return Ok(path);
  }

  /// Copies the image [bytes] to [path], through [temp], or to [inApp].
  Future<void> _storeCover({
    required Uint8List bytes,
    required File inApp,
    required FilePath path,
    required RootFolder root,
    required File temp,
  }) async {
    try {
      await temp.parent.create(recursive: true);
      await temp.writeAsBytes(bytes, flush: true);
      final saved = await _folder.save(
        temp,
        path,
        part: partName(temp, path),
        root: root,
      );
      if (saved case Err(:final failure)) {
        debugPrint('The folder refused the cover: $failure');
        await inApp.parent.create(recursive: true);
        await temp.copy(inApp.path);
      }
    } on FileSystemException catch (e) {
      debugPrint('Cover not saved: ${path.value}: $e');
    } finally {
      if (temp.existsSync()) await temp.delete();
    }
  }

  /// Writes `.podkast.json` into the new folder of [show], which it makes.
  Future<Result<void, FolderFailure>> _writeLink(
    RootFolder root,
    ShowFolder show,
    Podcast podcast,
  ) async {
    final temp = File('${_tempDirectory.path}/link-${_hash(show.value)}.json');
    try {
      await temp.parent.create(recursive: true);
      await temp.writeAsString(
        jsonEncode({'feedUrl': '${podcast.feedUrl}', 'title': podcast.title}),
        flush: true,
      );
      final link = show.file(linkFileName);
      final saved = await _folder.save(
        temp,
        link,
        part: partName(temp, link),
        root: root,
      );
      if (saved case Err()) return saved;
    } on FileSystemException catch (e) {
      return Err(LinkNotWritten('$e'));
    } finally {
      if (temp.existsSync()) await temp.delete();
    }
    await _library.addLink(show, podcast.feedUrl);
    return const Ok(null);
  }
}
