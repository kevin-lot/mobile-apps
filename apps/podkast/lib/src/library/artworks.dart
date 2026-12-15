/// The app's copies of the artworks, online or of the device: see [Artworks].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import 'artwork_files.dart';
import 'cover_seeds.dart';
import 'freshness.dart';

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
  final _checking = <Uri, Future<void>>{};

  /// First copies in progress, shared by concurrent callers.
  final _copying = <Uri, Future<Uint8List>>{};

  final _revisions = <Uri, int>{};

  final DateTime Function() _clock;
  final BaseCacheManager _copies;
  final CoverSeeds _seeds;

  /// The file of the copy of [url], checked first when it is old. Null when the
  /// image does not open.
  Future<String?> fileOf(Uri url) async {
    await refresh(url);
    try {
      if (await _copies.getFileFromCache('$url') == null) await _firstCopy(url);
    } on Exception catch (e) {
      debugPrint('Artwork not copied: $e');
      return null;
    }
    return (await _copies.getFileFromCache('$url'))?.file.path;
  }

  /// The image at [url], from the copy: made now when there is none. An old
  /// copy is checked after, so it shows at once.
  Future<Uint8List> load(Uri url) async {
    final copy = await _copies.getFileFromCache('$url');
    if (copy == null) return _firstCopy(url);
    final bytes = await copy.file.readAsBytes();
    unawaited(refresh(url));
    return bytes;
  }

  /// Checks the source of [url] when the copy is old, or at once with [force].
  /// A new image replaces the copy. After a failure, the copy stays.
  Future<void> refresh(Uri url, {bool force = false}) async {
    final copy = await _copies.getFileFromCache('$url');
    // Never shown: [load] makes the copy.
    if (copy == null) return;
    if (!force && _isFresh(copy)) return;
    await (_checking[url] ??= _check(url).whenComplete(() {
      _checking.remove(url);
    }));
  }

  /// How many times the image at [url] changed since the start of the app.
  int revisionOf(Uri url) => _revisions[url] ?? 0;

  Future<void> _check(Uri url) async {
    if (!await _replaceCopy(url)) return;
    await _noteChange(url);
  }

  Future<Uint8List> _firstCopy(Uri url) =>
      _copying[url] ??= _makeCopy(url).whenComplete(() {
        _copying.remove(url);
      });

  /// Never fresh for longer than [MaxAge.onlineArtwork]: the copies of the old
  /// versions have the date of the server, often in one year.
  bool _isFresh(FileInfo copy) {
    final left = copy.validTill.difference(_clock());
    return left > Duration.zero && left <= MaxAge.onlineArtwork;
  }

  Future<Uint8List> _makeCopy(Uri url) async {
    final copy = await _copies.downloadFile('$url');
    final bytes = await copy.file.readAsBytes();
    // The system can empty the cache: the image may have changed since.
    if (_seeds[url] != null) await _noteChange(url);
    return bytes;
  }

  /// The revision first: a read of the old colour then stores nothing.
  Future<void> _noteChange(Uri url) async {
    _revisions[url] = revisionOf(url) + 1;
    await _seeds.forget(url);
    notifyListeners();
  }

  /// Asks the source for the image. Whether another image is in the copy now.
  Future<bool> _replaceCopy(Uri url) async {
    try {
      final before = await _copies.getFileFromCache('$url');
      final old = await before?.file.readAsBytes();
      final after = await _copies.downloadFile('$url');
      if (after.file.path == before?.file.path) return false;
      // Some servers send the same image again.
      return !listEquals(old, await after.file.readAsBytes());
    } on Exception catch (e) {
      debugPrint('Artwork not checked: $e');
      return false;
    }
  }
}
