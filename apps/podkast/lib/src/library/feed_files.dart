/// The files of the podcasts folder that the app can delete: see [FeedFiles].
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../local/folder_names.dart';
import '../local/local_library.dart';
import '../models/addresses.dart';
import '../models/episode.dart';
import '../models/paths.dart';
import 'stored_feeds.dart';

/// Knows the files that are an episode of a subscribed feed. Every other file
/// can be the user's own: design/podkast/feature/downloads-in-folder.md.
class FeedFiles {
  FeedFiles({required this._library, required this._stored});

  /// The names that the app gives to the episodes of each feed. Empty before
  /// the first read: then no file can go.
  Map<FeedUrl, Set<FileKey>> _names = const {};

  StreamSubscription<void>? _following;

  final LocalLibrary _library;
  final StoredFeeds _stored;

  Future<void> dispose() async => _following?.cancel();

  /// Keeps the names up to date, and tells [onChange].
  Future<void> follow(VoidCallback onChange) async {
    await _following?.cancel();
    _following = _stored.watchLinkedEpisodes().listen((episodes) {
      _setNames(episodes);
      onChange();
    });
  }

  /// Whether the file at [path] is an episode of a subscribed feed: directly in
  /// the folder linked to this feed, with the name that the app gives.
  bool holds(FilePath path) {
    final show = _library.folder?.showOf(path);
    if (show == null || show.file(path.name) != path) return false;
    final feed = _library.feedOf(FolderUrl.ofShow(show));
    return _names[feed]?.contains(path.name.key) ?? false;
  }

  /// Reads the names now: a change can be on its way to [follow].
  Future<void> read() async => _setNames(await _stored.linkedEpisodes());

  void _setNames(Map<FeedUrl, List<Episode>> episodes) => _names = {
    for (final MapEntry(key: feed, :value) in episodes.entries)
      feed: {for (final episode in value) episodeFileName(episode).key},
  };
}
