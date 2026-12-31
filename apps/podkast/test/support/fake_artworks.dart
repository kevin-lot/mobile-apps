/// The artworks, read from their files with no copy.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:podkast/src/library/artworks.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:shared_result/result.dart';

/// A check asked for, of the image at [url].
extension type const ArtworkCheck._(({bool force, ArtworkUrl url}) _value) {
  const ArtworkCheck({
    required bool force,
    required ArtworkUrl url,
  }) : this._((force: force, url: url));

  /// The age of the copy does not count.
  bool get force {
    return _value.force;
  }

  ArtworkUrl get url {
    return _value.url;
  }
}

class FakeArtworks extends ChangeNotifier implements Artworks {
  final checks = <ArtworkCheck>[];

  final _changes = <ArtworkUrl, int>{};

  /// The image at [url] is another one now.
  void change(ArtworkUrl url) {
    _changes[url] = revisionOf(url) + 1;
    notifyListeners();
  }

  @override
  Future<File?> fileOf(ArtworkUrl url) async {
    return File.fromUri(url.value);
  }

  @override
  Future<Result<Uint8List, ArtworkNotRead>> load(ArtworkUrl url) async {
    try {
      return Ok(await File(url.value.toFilePath()).readAsBytes());
    } on FileSystemException catch (e) {
      return Err(ArtworkNotRead('$e'));
    }
  }

  @override
  Future<void> refresh(
    ArtworkUrl url, {
    bool force = false,
  }) async {
    checks.add(ArtworkCheck(force: force, url: url));
  }

  @override
  int revisionOf(ArtworkUrl url) {
    return _changes[url] ?? 0;
  }
}
