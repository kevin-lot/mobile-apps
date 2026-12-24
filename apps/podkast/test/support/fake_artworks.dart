/// The artworks, read from their files with no copy.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:podkast/src/library/artworks.dart';

/// A check asked for, of the image at [url].
extension type const ArtworkCheck._(({bool force, Uri url}) _value) {
  const ArtworkCheck({required bool force, required Uri url})
    : this._((force: force, url: url));

  /// The age of the copy does not count.
  bool get force => _value.force;

  Uri get url => _value.url;
}

class FakeArtworks extends ChangeNotifier implements Artworks {
  final checks = <ArtworkCheck>[];

  final _changes = <Uri, int>{};

  /// The image at [url] is another one now.
  void change(Uri url) {
    _changes[url] = revisionOf(url) + 1;
    notifyListeners();
  }

  @override
  Future<String?> fileOf(Uri url) async => url.toFilePath();

  @override
  Future<Uint8List> load(Uri url) => File(url.toFilePath()).readAsBytes();

  @override
  Future<void> refresh(Uri url, {bool force = false}) async =>
      checks.add(ArtworkCheck(force: force, url: url));

  @override
  int revisionOf(Uri url) => _changes[url] ?? 0;
}
