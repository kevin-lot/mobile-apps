/// The delete of episodes, with an undo: see [deleteWithUndo].
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/messages.dart';

import '../library/downloads.dart';
import '../models/podcast_episode.dart';
import 'texts.dart';

/// Takes [items] out of the lists until the message goes, then deletes their
/// files. The next delete during it has one message, and one undo, for the two.
Future<void> deleteWithUndo(
  Iterable<PodcastEpisode> items, {
  required DownloadManager downloads,
  required ScaffoldMessengerState messenger,
  required PodkastTexts texts,
}) async {
  final before = downloads.aside;
  final withoutFile = downloads.setAside(items);
  final files = downloads.aside;
  // A running or failed download has no file: it stops.
  // Not awaited: the message must come before the one of the next delete.
  unawaited(
    Future.wait(
      withoutFile.map(downloads.cancel),
    ),
  );
  if (files.length == before.length) return;
  final undone = await messenger.sayWithUndo(
    texts.episodesDeleted(count: files.length),
    undo: texts.undo,
  );
  if (undone) return downloads.putBack(files);
  // Another delete came during the message: its own message has these files.
  if (!files.containsAll(downloads.aside)) return;
  final left = await downloads.deleteAside(files);
  if (left > 0) messenger.say(texts.episodesNotDeleted(count: left));
}
