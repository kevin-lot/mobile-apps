/// The delete of one episode, with an undo: see [deleteWithUndo].
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/messages.dart';

import '../library/downloads.dart';
import '../models/podcast_episode.dart';
import 'texts.dart';

/// Takes [item] out of the lists. Its file goes with the message, unless the
/// user taps "Undo". A running or failed download has no file: it stops.
Future<void> deleteWithUndo(
  PodcastEpisode item, {
  required DownloadManager downloads,
  required ScaffoldMessengerState messenger,
  required PodkastTexts texts,
}) async {
  final path = downloads.setAside(item);
  if (path == null) return downloads.cancel(item);
  final undone = await messenger.sayWithUndo(
    texts.episodeDeleted,
    undo: texts.undo,
  );
  if (undone) return downloads.putBack(path);
  if (await downloads.deleteAside(item, path)) return;
  messenger.say(texts.episodesNotDeleted(count: 1));
}
