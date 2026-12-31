/// A link that has podcasts, for a friend who has Podkast: see
/// [writeShareLink] and [readShareLink].
library;

import 'dart:convert';
import 'dart:io' show zlib;
import 'dart:math' as math;

import 'package:shared_app/app_flavor.dart';
import 'package:shared_result/result.dart';

import '../models/addresses.dart';
import '../models/podcast.dart';

/// The version of the data. A change that an older app cannot read increases
/// it.
const _format = 1;

/// A link comes from anyone. Thousands of podcasts are far below.
const _longestData = 200 * 1000;

const _longestText = 1000 * 1000;

const _scheme = isDevApp ? 'podkast-dev' : 'podkast';

/// The bytes to inflate at once. They become 1000 times more at most: a small
/// link cannot fill the memory before the check of [_longestText].
const _sliceLength = 1024;

/// Each app reads the links of the other one.
final _link = RegExp(r'podkast(?:-dev)?://import/(\d{1,6})/([\w-]*)');

/// Why a text gives no podcasts.
sealed class ShareLinkFailure implements Failure {
  const ShareLinkFailure();

  @override
  String toString() {
    return message;
  }
}

/// A part of the link is missing, or it is not the data of a Podkast.
final class LinkDamaged extends ShareLinkFailure {
  const LinkDamaged();

  @override
  String get message {
    return 'Damaged';
  }
}

/// The link comes from a newer Podkast.
final class LinkTooNew extends ShareLinkFailure {
  const LinkTooNew();

  @override
  String get message {
    return 'From a newer version';
  }
}

/// The text has no link of Podkast.
final class NoShareLink extends ShareLinkFailure {
  const NoShareLink();

  @override
  String get message {
    return 'No link';
  }
}

/// The bytes of a text, as they come.
class _TextBytes implements Sink<List<int>> {
  final bytes = <int>[];

  bool get isTooLong {
    return bytes.length > _longestText;
  }

  @override
  void add(List<int> data) {
    bytes.addAll(data);
  }

  @override
  void close() {}
}

/// The podcasts of the link in [text], once each. The link can be in the middle
/// of a message.
Result<List<Podcast>, ShareLinkFailure> readShareLink(String text) {
  final link = _link.firstMatch(text);
  final format = link?.group(1);
  final data = link?.group(2);
  if (format == null || data == null) return const Err(NoShareLink());
  if (int.parse(format) > _format) return const Err(LinkTooNew());
  if (data.length > _longestData) return const Err(LinkDamaged());
  try {
    return _inflated(data).andThen((text) {
      final podcasts = _podcastsOf(jsonDecode(text));
      return podcasts.isEmpty ? const Err(LinkDamaged()) : Ok(podcasts);
    });
  } on FormatException {
    return const Err(LinkDamaged());
  }
}

/// The titles and the feeds of [podcasts], in the order given.
String writeShareLink(List<Podcast> podcasts) {
  final text = jsonEncode([
    for (final podcast in podcasts) [podcast.title, '${podcast.feedUrl}'],
  ]);
  final data = base64Url.encode(zlib.encode(utf8.encode(text)));
  // A messaging app can leave the "=" out of the link.
  return '$_scheme://import/$_format/${data.replaceAll('=', '')}';
}

Result<String, ShareLinkFailure> _inflated(String data) {
  final deflated = base64Url.decode(base64Url.normalize(data));
  final text = _TextBytes();
  final input = zlib.decoder.startChunkedConversion(text);
  for (var start = 0; start < deflated.length; start += _sliceLength) {
    final end = math.min(start + _sliceLength, deflated.length);
    input.add(deflated.sublist(start, end));
    if (text.isTooLong) return const Err(LinkDamaged());
  }
  input.close();
  if (text.isTooLong) return const Err(LinkDamaged());
  return Ok(utf8.decode(text.bytes));
}

Podcast? _podcastOf(Object? entry) {
  if (entry case [final String title, final String address]) {
    final feed = FeedUrl.tryParse(address);
    if (feed == null || feed.isFolder || feed.value.host.isEmpty) return null;
    final name = title.trim();
    return Podcast(
      feedUrl: feed,
      title: name.isEmpty ? feed.value.host : name,
    );
  }
  return null;
}

List<Podcast> _podcastsOf(Object? entries) {
  final seen = <String>{};
  return [
    if (entries is List<Object?>)
      for (final entry in entries)
        if (_podcastOf(entry) case final podcast? when seen.add(podcast.feedUrl.sameFeedKey)) podcast,
  ];
}
