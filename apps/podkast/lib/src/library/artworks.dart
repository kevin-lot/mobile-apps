/// The app's copies of the artworks, online or of the device: see [Artworks].
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

import '../local/folder_failure.dart';
import '../models/addresses.dart';
import 'artwork_files.dart';
import 'cover_seeds.dart';
import 'freshness.dart';

/// The source of an artwork does not give its image.
final class ArtworkNotRead implements Failure {
  const ArtworkNotRead(this.message);

  @override
  final String message;

  @override
  String toString() => message;
}

/// Keeps one copy of each artwork, and shows only the copy. A check replaces it
/// when the image changed. Rules: design/podkast/feature/artworks.md.
class Artworks extends ChangeNotifier {
  Artworks({
    required this._seeds,
    DateTime Function()? clock,
    BaseCacheManager? copies,
  }) : _clock = clock ?? DateTime.now,
       _copies = copies ?? artworkCopies();

  /// Checks in progress, shared as [_copying]: one change counts once.
  final _checking = <ArtworkUrl, Future<void>>{};

  /// First copies in progress, shared by concurrent callers.
  final _copying = <ArtworkUrl, Future<Result<Uint8List, ArtworkNotRead>>>{};

  final _revisions = <ArtworkUrl, int>{};

  final DateTime Function() _clock;
  final BaseCacheManager _copies;
  final CoverSeeds _seeds;

  /// The file of the copy of [url], checked first when it is old. Null when the
  /// image does not open.
  Future<String?> fileOf(ArtworkUrl url) async {
    await refresh(url);
    if (await _copies.getFileFromCache('$url') == null) {
      if (await _firstCopy(url) case Err(:final failure)) {
        debugPrint('Artwork not copied: $failure');
        return null;
      }
    }
    return (await _copies.getFileFromCache('$url'))?.file.path;
  }

  /// The image at [url], from the copy: made now when there is none. An old
  /// copy is checked after, so it shows at once.
  Future<Result<Uint8List, ArtworkNotRead>> load(ArtworkUrl url) async {
    final copy = await _copies.getFileFromCache('$url');
    if (copy == null) return _firstCopy(url);
    final bytes = await _bytesOf(copy);
    unawaited(refresh(url));
    return bytes;
  }

  /// Checks the source of [url] when the copy is old, or at once with [force].
  /// A new image replaces the copy. After a failure, the copy stays.
  Future<void> refresh(ArtworkUrl url, {bool force = false}) async {
    final copy = await _copies.getFileFromCache('$url');
    // Never shown: [load] makes the copy.
    if (copy == null) return;
    if (!force && _isFresh(copy)) return;
    await (_checking[url] ??= _check(url).whenComplete(() {
      _checking.remove(url);
    }));
  }

  /// How many times the image at [url] changed since the start of the app.
  int revisionOf(ArtworkUrl url) => _revisions[url] ?? 0;

  /// The image in [copy]. The system can empty the cache at any time.
  Future<Result<Uint8List, ArtworkNotRead>> _bytesOf(FileInfo copy) async {
    try {
      return Ok(await copy.file.readAsBytes());
    } on FileSystemException catch (e) {
      return Err(ArtworkNotRead('$e'));
    }
  }

  Future<void> _check(ArtworkUrl url) async {
    if (!await _replaceCopy(url)) return;
    await _noteChange(url);
  }

  /// The new copy that the cache library makes. It throws what [ArtworkSource]
  /// throws.
  Future<Result<FileInfo, ArtworkNotRead>> _download(ArtworkUrl url) async {
    try {
      final copy = await answerOf(_copies.downloadFile('$url'));
      return copy.mapFailure((failure) => ArtworkNotRead(failure.message));
    } on FolderFailure catch (failure) {
      return Err(ArtworkNotRead(failure.message));
    }
  }

  Future<Result<Uint8List, ArtworkNotRead>> _firstCopy(ArtworkUrl url) =>
      _copying[url] ??= _makeCopy(url).whenComplete(() {
        // This is the future that the callers have: they read it.
        // ignore: hardening/no_ignored_result
        _copying.remove(url);
      });

  /// Never fresh for longer than [MaxAge.onlineArtwork]: the copies of the old
  /// versions have the date of the server, often in one year.
  bool _isFresh(FileInfo copy) {
    final left = copy.validTill.difference(_clock());
    return left > Duration.zero && left <= MaxAge.onlineArtwork;
  }

  Future<Result<Uint8List, ArtworkNotRead>> _makeCopy(ArtworkUrl url) async {
    switch (await _download(url)) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final copy):
        final bytes = await _bytesOf(copy);
        // The system can empty the cache: the image may have changed since.
        if (_seeds[url] != null) await _noteChange(url);
        return bytes;
    }
  }

  /// The revision first: a read of the old colour then stores nothing.
  Future<void> _noteChange(ArtworkUrl url) async {
    _revisions[url] = revisionOf(url) + 1;
    await _seeds.forget(url);
    notifyListeners();
  }

  /// Asks the source for the image. Whether another image is in the copy now.
  Future<bool> _replaceCopy(ArtworkUrl url) async {
    final before = await _copies.getFileFromCache('$url');
    final old = before == null ? null : await _bytesOf(before);
    switch (await _download(url)) {
      case Err(:final failure):
        debugPrint('Artwork not checked: $failure');
        return false;
      case Ok(value: final after) when after.file.path == before?.file.path:
        return false;
      case Ok(value: final after):
        return switch ((old, await _bytesOf(after))) {
          // Some servers send the same image again.
          (Ok(value: final old), Ok(value: final bytes)) => !listEquals(
            old,
            bytes,
          ),
          (_, Ok()) => true,
          (_, Err()) => false,
        };
    }
  }
}
