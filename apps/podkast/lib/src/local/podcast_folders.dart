/// Where a download goes in the podcasts folder: see [PodcastFolders].
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/podcast_index_client.dart' show PodcastIndexClient;
import '../models/podcast.dart';
import '../models/podcast_episode.dart';
import 'folder_access.dart';
import 'folder_names.dart';
import 'local_library.dart';
import 'local_scanner.dart' show LocalFolderMissing, savedCoverFile;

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
  final _covers = <String>{};

  /// The folder of each podcast being found: two downloads make one folder.
  final _finding = <Uri, Future<String>>{};

  /// Where a cover goes when the folder refuses images: see `savedCoverFile`.
  final String _coversDirectory;

  final FolderAccess _folder;
  final http.Client _httpClient;
  final LocalLibrary _library;
  final String _tempDirectory;

  static String _hash(String text) =>
      sha1.convert(utf8.encode(text)).toString();

  static String _nameKey(String path) => path.split('/').last.toLowerCase();

  /// The folder of [podcast] in [root]: the one linked to its feed, or a new
  /// one, `<title>`, then `<title> (2)` when another folder has this name.
  Future<String> folderFor(String root, Podcast podcast) {
    final feed = podcast.feedUrl;
    // A block: remove() gives this future, that whenComplete would wait for.
    return _finding[feed] ??= _find(root, podcast).whenComplete(() {
      _finding.remove(feed);
    });
  }

  /// Copies the downloaded [source] of [item] into the folder [root], in place
  /// of a file of the same name. Returns the path of the file.
  Future<String> save(String root, PodcastEpisode item, File source) async {
    final folder = await folderFor(root, item.podcast);
    final path = '$folder/${episodeFileName(item.episode)}';
    final files = await _folder.files(root, folder, recursive: false);
    await _deleteParts(root, files);
    for (final file in files) {
      if (_nameKey(file.path) == _nameKey(path)) {
        await _folder.delete(root, file.path);
      }
    }
    await _folder.save(
      source,
      path,
      part: partName(source.path, path),
      root: root,
    );
    await _saveCover(root, folder, item.podcast, files);
    return path;
  }

  /// Deletes the hidden copies among [files] that a killed download left. A
  /// file that it cannot delete stays.
  Future<void> _deleteParts(String root, List<FolderFile> files) async {
    final staleBefore = DateTime.now().subtract(_partStaleAfter);
    for (final file in files) {
      if (!isPartName(file.path.split('/').last)) continue;
      if (file.modified.isAfter(staleBefore)) continue;
      try {
        await _folder.delete(root, file.path);
      } on Exception catch (e) {
        debugPrint('Part file not deleted: $e');
      }
    }
  }

  Future<String> _find(String root, Podcast podcast) async {
    final feed = podcast.feedUrl;
    if (_library.folderOf(feed) case final linked?) {
      final path = _withoutSlash(linked.toFilePath());
      if (await _linkOf(root, path) == feed) return path;
    }
    for (var n = 1; n <= _maxFolders; n++) {
      final path = '$root/${podcastFolderName(podcast.title, n)}';
      final List<FolderFile> files;
      try {
        files = await _folder.files(root, path, recursive: false);
      } on LocalFolderMissing {
        await _writeLink(root, path, podcast);
        return path;
      }
      final hasLink = files.any((f) => _nameKey(f.path) == linkFileName);
      if (hasLink && await _linkOf(root, path) == feed) {
        await _library.addLink(path, feed);
        return path;
      }
    }
    throw FileSystemException('No free folder', podcast.title);
  }

  /// The feed that `.podkast.json` names in the folder at [path], if any.
  Future<Uri?> _linkOf(String root, String path) async {
    try {
      final bytes = await _folder.read(root, '$path/$linkFileName');
      return switch (jsonDecode(utf8.decode(bytes))) {
        {'feedUrl': final String url} => Uri.tryParse(url),
        _ => null,
      };
    } on Exception {
      return null;
    }
  }

  /// `cover.jpg` (or `.png`, `.webp`), unless the folder has one; in the app
  /// when the folder refuses it. A failure is fine: file covers show.
  Future<void> _saveCover(
    String root,
    String folder,
    Podcast podcast,
    List<FolderFile> files,
  ) async {
    final artwork = podcast.artworkUrl;
    if (artwork == null) return;
    final hasCover = files.any((f) => _nameKey(f.path).startsWith('cover.'));
    final inApp = savedCoverFile(_coversDirectory, folder);
    if (hasCover || inApp.existsSync() || !_covers.add(folder)) return;
    final extension = switch (extensionOf(artwork.path)) {
      '.png' => '.png',
      '.webp' => '.webp',
      _ => '.jpg',
    };
    final temp = File('$_tempDirectory/cover-${_hash(folder)}.tmp');
    try {
      final response = await _httpClient.get(
        artwork,
        headers: {'User-Agent': PodcastIndexClient.userAgent},
      );
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}', uri: artwork);
      }
      await temp.parent.create(recursive: true);
      await temp.writeAsBytes(response.bodyBytes, flush: true);
      final path = '$folder/cover$extension';
      try {
        await _folder.save(
          temp,
          path,
          part: partName(temp.path, path),
          root: root,
        );
      } on Exception catch (e) {
        debugPrint('The folder refused the cover: $e');
        await inApp.parent.create(recursive: true);
        await temp.copy(inApp.path);
      }
    } on Exception catch (e) {
      debugPrint('Cover of ${podcast.title} not saved: $e');
    } finally {
      if (temp.existsSync()) await temp.delete();
    }
  }

  String _withoutSlash(String path) =>
      path.endsWith('/') ? path.substring(0, path.length - 1) : path;

  /// Writes `.podkast.json` into the new folder at [path], which it makes.
  Future<void> _writeLink(String root, String path, Podcast podcast) async {
    final temp = File('$_tempDirectory/link-${_hash(path)}.json');
    try {
      await temp.parent.create(recursive: true);
      await temp.writeAsString(
        jsonEncode({'feedUrl': '${podcast.feedUrl}', 'title': podcast.title}),
        flush: true,
      );
      final link = '$path/$linkFileName';
      await _folder.save(
        temp,
        link,
        part: partName(temp.path, link),
        root: root,
      );
    } finally {
      if (temp.existsSync()) await temp.delete();
    }
    await _library.addLink(path, podcast.feedUrl);
  }
}
