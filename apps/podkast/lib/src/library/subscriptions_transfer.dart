/// Exporting and importing the subscriptions as OPML: see
/// [exportSubscriptions] and [importSubscriptions].
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_result/result.dart';

import '../models/addresses.dart';
import '../models/podcast.dart';
import 'export_name.dart';
import 'feed_repository.dart';
import 'library_order.dart';
import 'opml.dart';
import 'subscriptions.dart';

/// The feeds of an OPML file: the new ones, and those of the library.
extension type const ImportCount._(({int added, int already}) _value) {
  const ImportCount({required int added, required int already})
    : this._((added: added, already: already));

  int get added => _value.added;

  int get already => _value.already;
}

/// The file of the export is not in its folder. [cause] comes from the system.
final class ExportNotWritten implements Failure {
  const ExportNotWritten(this.cause);

  final String cause;

  @override
  String get message => 'Not written: $cause';

  @override
  String toString() => message;
}

/// Writes the subscriptions, in the order of the library ([positions]), to
/// `podkast-subscriptions-<yyyy-mm-dd>.opml` in [folder]. No folder show.
Future<Result<File, ExportNotWritten>> exportSubscriptions(
  SubscriptionStore subscriptions,
  Directory folder, {
  required Map<FeedUrl, int> positions,
  DateTime? now,
}) async {
  final at = now ?? DateTime.now();
  final file = File(
    '${folder.path}/${exportName('subscriptions', 'opml', at)}',
  );
  final podcasts = inLibraryOrder(subscriptions.podcasts, positions);
  try {
    await file.parent.create(recursive: true);
    return Ok(await file.writeAsString(writeOpml(podcasts, now: at)));
  } on FileSystemException catch (e) {
    return Err(ExportNotWritten(e.osError?.message ?? e.message));
  }
}

/// Subscribes to the new feeds of [opml], in its order, then reads them for
/// artwork and episodes.
Future<Result<ImportCount, NotOpml>> importSubscriptions(
  String opml,
  SubscriptionStore subscriptions,
  FeedRepository feeds,
) async {
  final List<Podcast> listed;
  switch (readOpml(opml)) {
    case Err(:final failure):
      return Err(failure);
    case Ok(:final value):
      listed = value;
  }
  final added = [
    for (final podcast in listed)
      if (!subscriptions.isSubscribed(podcast.feedUrl)) podcast,
  ];
  for (final podcast in added) {
    await subscriptions.subscribe(podcast);
  }
  unawaited(_completeFromFeeds(added, feeds));
  return Ok(
    ImportCount(added: added.length, already: listed.length - added.length),
  );
}

/// An OPML file names only a feed and a title. Reading the feed fills the
/// podcast's row, which the subscription shows.
Future<void> _completeFromFeeds(
  List<Podcast> added,
  FeedRepository feeds,
) async {
  await feeds.refreshAll(added);
  debugPrint('Imported ${added.length} subscriptions');
}
