/// Exporting and importing the subscriptions as OPML: see
/// [exportSubscriptions] and [importSubscriptions].
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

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

/// Writes the subscriptions, in the order of the library ([positions]), to
/// `podkast-subscriptions-<yyyy-mm-dd>.opml` in [folder]. No folder show.
Future<File> exportSubscriptions(
  SubscriptionStore subscriptions,
  String folder, {
  required Map<String, int> positions,
  DateTime? now,
}) async {
  final at = now ?? DateTime.now();
  final file = File('$folder/${exportName('subscriptions', 'opml', at)}');
  await file.parent.create(recursive: true);
  final podcasts = inLibraryOrder(subscriptions.podcasts, positions);
  return file.writeAsString(writeOpml(podcasts, now: at));
}

/// Subscribes to the new feeds of [opml], in its order, then reads them for
/// artwork and episodes. Throws a [FormatException] when not OPML.
Future<ImportCount> importSubscriptions(
  String opml,
  SubscriptionStore subscriptions,
  FeedRepository feeds,
) async {
  final listed = readOpml(opml);
  final added = [
    for (final podcast in listed)
      if (!subscriptions.isSubscribed(podcast.feedUrl)) podcast,
  ];
  for (final podcast in added) {
    await subscriptions.subscribe(podcast);
  }
  unawaited(_completeFromFeeds(added, feeds));
  return ImportCount(
    added: added.length,
    already: listed.length - added.length,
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
