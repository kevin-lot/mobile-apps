/// Exporting and importing the subscriptions as OPML: see
/// [exportSubscriptions] and [importSubscriptions].
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../models/podcast.dart';
import 'export_name.dart';
import 'feed_repository.dart';
import 'opml.dart';
import 'subscriptions.dart';

/// The feeds of an OPML file: the new ones, and those of the library.
extension type const ImportCount._(({int added, int already}) _value) {
  const ImportCount({
    required int added,
    required int already,
  }) : this._((added: added, already: already));

  int get added {
    return _value.added;
  }

  int get already {
    return _value.already;
  }
}

/// The file of the export is not in its folder. [cause] comes from the system.
final class ExportNotWritten implements Failure {
  const ExportNotWritten(this.cause);

  final String cause;

  @override
  String get message {
    return 'Not written: $cause';
  }

  @override
  String toString() {
    return message;
  }
}

/// Subscribes to the new ones of [podcasts], in their order, then reads their
/// feeds for artwork and episodes.
Future<ImportCount> addPodcasts({
  required FeedRepository feeds,
  required List<Podcast> podcasts,
  required SubscriptionStore subscriptions,
}) async {
  final added = [
    for (final podcast in podcasts)
      if (!subscriptions.isSubscribed(podcast.feedUrl)) podcast,
  ];
  for (final podcast in added) {
    await subscriptions.subscribe(podcast);
  }
  unawaited(_completeFromFeeds(added, feeds));
  return ImportCount(
    added: added.length,
    already: podcasts.length - added.length,
  );
}

/// Writes [podcasts], in the order given, to
/// `podkast-subscriptions-<yyyy-mm-dd>.opml` in [folder].
Future<Result<File, ExportNotWritten>> exportSubscriptions(
  List<Podcast> podcasts,
  Directory folder, {
  DateTime? now,
}) async {
  final at = now ?? DateTime.now();
  final file = File('${folder.path}/${exportName(at: at, extension: 'opml', kind: 'subscriptions')}');
  try {
    await file.parent.create(recursive: true);
    return Ok(await file.writeAsString(writeOpml(podcasts, now: at)));
  } on FileSystemException catch (e) {
    return Err(
      ExportNotWritten(
        e.osError?.message ?? e.message,
      ),
    );
  }
}

/// Subscribes to the new feeds of [opml], as [addPodcasts].
Future<Result<ImportCount, NotOpml>> importSubscriptions({
  required FeedRepository feeds,
  required String opml,
  required SubscriptionStore subscriptions,
}) async {
  return switch (readOpml(opml)) {
    Err(:final failure) => Err(failure),
    Ok(:final value) => Ok(
      await addPodcasts(
        feeds: feeds,
        podcasts: value,
        subscriptions: subscriptions,
      ),
    ),
  };
}

/// An OPML file or a link names only a feed and a title. Reading the feed fills the
/// podcast's row, which the subscription shows.
Future<void> _completeFromFeeds(
  List<Podcast> added,
  FeedRepository feeds,
) async {
  await feeds.refreshAll(added);
  debugPrint('Imported ${added.length} subscriptions');
}
