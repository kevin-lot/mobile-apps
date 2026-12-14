/// The artworks, read from their files with no copy.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:podkast/src/library/artworks.dart';

class FakeArtworks extends ChangeNotifier implements Artworks {
  /// The checks asked for: the image, and whether the age counts.
  final checks = <(Uri, {bool force})>[];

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
      checks.add((url, force: force));

  @override
  int revisionOf(Uri url) => _changes[url] ?? 0;
}
