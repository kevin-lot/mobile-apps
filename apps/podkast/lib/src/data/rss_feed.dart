import 'dart:convert';
import 'dart:isolate';

import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';
import 'package:xml/xml.dart';

import '../models/addresses.dart';
import '../models/byte_size.dart';
import '../models/chapter.dart';
import '../models/episode.dart';
import '../models/podcast.dart';
import '../models/versions.dart';
import 'episode_identity.dart';
import 'podcast_index_client.dart' show PodcastIndexClient;
import 'size_limits.dart';
import 'source_failure.dart';

const _contentNs = 'http://purl.org/rss/1.0/modules/content/';
const _itunesNs = 'http://www.itunes.com/dtds/podcast-1.0.dtd';

/// The longest duration kept: more is a broken feed.
const _maxDuration = Duration(hours: 1000);

const _months = {
  'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6, //
  'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12,
};

/// The Podcasting 2.0 namespace: its official URI, and the old one that
/// some feeds still use.
const _podcastNs = {
  'https://github.com/Podcastindex-org/podcast-namespace/blob/main/docs/1.0.md',
  'https://podcastindex.org/namespace/1.0',
};

const _podloveNs = 'http://podlove.org/simple-chapters';

const _zones = {
  'UT': 0, 'GMT': 0, 'Z': 0, 'UTC': 0, //
  'EST': -5, 'EDT': -4, 'CST': -6, 'CDT': -5,
  'MST': -7, 'MDT': -6, 'PST': -8, 'PDT': -7,
};

final _rfc822 = RegExp(
  r'^(?:[A-Za-z]{3},?\s+)?(\d{1,2})\s+([A-Za-z]{3})[a-z]*\s+(\d{2,4})\s+'
  r'(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([+-]\d{4}|[A-Za-z]+)?$',
);

/// The outcome of a conditional feed download.
sealed class FeedFetch {
  const FeedFetch();
}

/// Downloads a feed, conditionally: with the `ETag` and `Last-Modified` of
/// the previous response, an unchanged feed costs a body-less 304.
abstract interface class FeedFetcher {
  Future<Result<FeedFetch, SourceFailure>> fetchFeed(
    FeedUrl feedUrl, {
    ETag? etag,
    LastModified? lastModified,
  });
}

/// The feed changed (or no validators were sent): its content, and the
/// validators to send next time.
class FeedFetched extends FeedFetch {
  const FeedFetched(
    this.feed, {
    this.etag,
    this.lastModified,
  });

  final ETag? etag;
  final PodcastFeed feed;
  final LastModified? lastModified;
}

/// HTTP 304: unchanged since the validators sent.
class FeedNotModified extends FeedFetch {
  const FeedNotModified();
}

/// A parsed RSS feed: the show metadata and its episodes, newest first.
class PodcastFeed {
  const PodcastFeed({
    required this.episodes,
    required this.podcast,
    this.cachedAt,
  });

  /// For a stored feed: when it was last read from the network.
  final DateTime? cachedAt;

  final List<Episode> episodes;
  final Podcast podcast;
}

/// Downloads and parses podcast RSS feeds.
class RssFeedClient implements FeedFetcher {
  RssFeedClient({http.Client? httpClient}) : _http = httpClient ?? newHttpClient();

  final http.Client _http;

  void close() {
    _http.close();
  }

  @override
  Future<Result<FeedFetch, SourceFailure>> fetchFeed(
    FeedUrl feedUrl, {
    ETag? etag,
    LastModified? lastModified,
  }) async {
    final request = http.Request('GET', feedUrl.value)
      ..headers.addAll({
        'User-Agent': PodcastIndexClient.userAgent,
        'If-None-Match': ?etag?.value,
        'If-Modified-Since': ?lastModified?.value,
      });
    switch (await openedOf(_http.send(request))) {
      case Err(failure: BadStatus(statusCode: StatusCode.notModified)):
        return const Ok(FeedNotModified());
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final response):
        final feed = await _read(response, feedUrl);
        return feed.map(
          (feed) => FeedFetched(
            feed,
            etag: ETag.tryParse(response.headers['etag']),
            lastModified: LastModified.tryParse(response.headers['last-modified']),
          ),
        );
    }
  }

  Future<Result<PodcastFeed, SourceFailure>> _read(
    http.StreamedResponse response,
    FeedUrl feedUrl,
  ) async {
    return switch (await answerOf(response.bytesUpTo(maxFeedBytes.value))) {
      Err(:final failure) => Err(AnswerNotRead(failure)),
      // Off the UI's isolate: a long-running show's feed is megabytes of XML.
      // Feeds are almost always UTF-8, but servers often omit the charset.
      Ok(value: final bytes) => await Isolate.run(
        () => parseRssFeed(
          utf8.decode(bytes, allowMalformed: true),
          feedUrl: feedUrl,
        ),
      ),
    };
  }
}

/// Parses `<itunes:duration>`: `HH:MM:SS`, `MM:SS` or plain seconds. Null
/// for garbage, `NaN`, `Infinity` or more than [_maxDuration].
Duration? parseItunesDuration(String? value) {
  if (value == null) return null;
  final parts = value.trim().split(':');
  if (parts.length > 3) return null;
  var seconds = 0;
  for (final part in parts) {
    final n = num.tryParse(part);
    if (n == null || !n.isFinite || n < 0) return null;
    if (n > _maxDuration.inSeconds) return null;
    seconds = seconds * 60 + n.floor();
  }
  if (seconds > _maxDuration.inSeconds) return null;
  return Duration(seconds: seconds);
}

/// Parses a Normal Play Time, the start of a Podlove chapter: `HH:MM:SS`,
/// `MM:SS` or `SS`, each with optional `.mmm`. Null for garbage.
Duration? parseNormalPlayTime(String? value) {
  if (value == null) return null;
  final parts = value.trim().split(':');
  if (parts.length > 3) return null;
  final seconds = num.tryParse(parts.last);
  if (seconds == null || !seconds.isFinite || seconds < 0) return null;
  // Hours and minutes, in minutes.
  var whole = 0;
  for (final part in parts.take(parts.length - 1)) {
    final n = int.tryParse(part);
    if (n == null || n < 0) return null;
    whole = whole * 60 + n;
  }
  final ms = ((whole * 60 + seconds) * 1000).round();
  if (ms > _maxDuration.inMilliseconds) return null;
  return Duration(milliseconds: ms);
}

/// Parses an RFC 822 `<pubDate>` to UTC. Falls back to ISO 8601, because
/// some feeds use it against the spec.
DateTime? parseRfc822Date(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  final match = _rfc822.firstMatch(trimmed);
  if (match == null) return DateTime.tryParse(trimmed)?.toUtc();

  if (match.groups(const [1, 2, 3, 4, 5]) case [
    final day?,
    final monthName?,
    final yearText?,
    final hour?,
    final minute?,
  ]) {
    final month = _months[monthName.toLowerCase()];
    if (month == null) return null;
    var year = int.parse(yearText);
    if (year < 100) year += year < 70 ? 2000 : 1900;

    return DateTime.utc(
      year,
      month,
      int.parse(day),
      int.parse(hour),
      int.parse(minute),
      int.parse(match[6] ?? '0'),
    ).subtract(_zoneOffset(match[7]));
  }
  return null;
}

/// Parses an RSS 2.0 podcast feed (with iTunes extensions).
Result<PodcastFeed, SourceFailure> parseRssFeed(
  String xml, {
  required FeedUrl feedUrl,
}) {
  final XmlDocument document;
  try {
    document = XmlDocument.parse(xml);
  } on XmlException catch (e) {
    return Err(
      UnreadableAnswer(
        'Invalid XML: ${e.message}',
      ),
    );
  }

  final channel = document.findAllElements('channel').firstOrNull;
  if (channel == null) {
    return const Err(UnreadableAnswer('Not an RSS feed'));
  }

  final channelImage =
      _online(
        _itunes(channel, 'image')?.getAttribute('href'),
        ArtworkUrl.new,
      ) ??
      _online(
        channel.getElement('image')?.getElement('url')?.innerText,
        ArtworkUrl.new,
      );

  final podcast = Podcast(
    artworkUrl: channelImage,
    author: _itunesText(channel, 'author'),
    description: _text(channel, 'description') ?? _itunesText(channel, 'summary'),
    feedUrl: feedUrl,
    link: _uri(_text(channel, 'link')),
    title: _text(channel, 'title') ?? 'Untitled podcast',
  );

  // Identifiers made unique in feed order, before sorting.
  final episodes = uniqueEpisodes([
    for (final item in channel.findElements('item')) ?_parseEpisode(item, fallbackImage: channelImage),
  ])..sort(_newestFirst);

  return Ok(
    PodcastFeed(
      episodes: episodes,
      podcast: podcast,
    ),
  );
}

/// The Podcasting 2.0 chapters file of [item], when it is JSON.
ChaptersUrl? _chaptersUrl(XmlElement item) {
  for (final element in item.findElements('chapters', namespaceUri: '*')) {
    if (!_podcastNs.contains(element.namespaceUri)) continue;
    final type = element.getAttribute('type') ?? '';
    if (!type.contains('json')) continue;
    return _online(
      element.getAttribute('url'),
      ChaptersUrl.new,
    );
  }
  return null;
}

XmlElement? _itunes(
  XmlElement parent,
  String name,
) {
  return parent.findElements(name, namespaceUri: _itunesNs).firstOrNull;
}

String? _itunesText(
  XmlElement parent,
  String name,
) {
  return _text(parent, name, namespace: _itunesNs);
}

int _newestFirst(
  Episode a,
  Episode b,
) {
  final da = a.publishedAt, db = b.publishedAt;
  if (da == null && db == null) return 0;
  if (da == null) return 1;
  if (db == null) return -1;
  return db.compareTo(da);
}

/// [value] as a [type] of address, when it is an `http` or `https` URL. A feed
/// must not point the player at a local file or another protocol.
T? _online<T>(
  String? value,
  T Function(Uri) type,
) {
  return switch (_uri(value)) {
    final url? => type(url),
    null => null,
  };
}

Episode? _parseEpisode(
  XmlElement item, {
  ArtworkUrl? fallbackImage,
}) {
  final enclosure = item.getElement('enclosure');
  final audioUrl = _online(
    enclosure?.getAttribute('url'),
    AudioUrl.new,
  );
  if (audioUrl == null) return null; // Not playable: skip it.

  final publishedAt = parseRfc822Date(_text(item, 'pubDate'));
  return Episode(
    audioUrl: audioUrl,
    chapters: _podloveChapters(item),
    chaptersUrl: _chaptersUrl(item),
    description:
        _text(item, 'encoded', namespace: _contentNs) ?? _text(item, 'description') ?? _itunesText(item, 'summary'),
    duration: parseItunesDuration(_itunesText(item, 'duration')),
    guid: episodeIdFor(
      audioUrl: audioUrl,
      guid: _text(item, 'guid'),
      publishedAt: publishedAt,
    ),
    imageUrl:
        _online(
          _itunes(item, 'image')?.getAttribute('href'),
          ArtworkUrl.new,
        ) ??
        fallbackImage,
    link: _uri(_text(item, 'link')),
    mimeType: enclosure?.getAttribute('type'),
    publishedAt: publishedAt,
    sizeInBytes: ByteSize.tryParse(int.tryParse(enclosure?.getAttribute('length') ?? '')),
    title: _text(item, 'title') ?? 'Untitled episode',
  );
}

List<Chapter> _podloveChapters(XmlElement item) {
  final list = item.findElements('chapters', namespaceUri: _podloveNs).firstOrNull;
  if (list == null) return const [];
  return sortedChapters([
    for (final chapter in list.findElements('chapter', namespaceUri: _podloveNs))
      if (parseNormalPlayTime(chapter.getAttribute('start')) case final start?)
        Chapter(
          start: start,
          title: chapter.getAttribute('title') ?? '',
        ),
  ]);
}

String? _text(
  XmlElement parent,
  String name, {
  String? namespace,
}) {
  final element = namespace == null
      ? parent.getElement(name)
      : parent.findElements(name, namespaceUri: namespace).firstOrNull;
  final text = element?.innerText.trim();
  return text == null || text.isEmpty ? null : text;
}

Uri? _uri(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.isScheme('http') && !uri.isScheme('https')) {
    return null;
  }
  return uri;
}

/// The offset of an RFC 822 zone: `+hhmm`, `-hhmm`, or a name like `GMT`.
Duration _zoneOffset(String? zone) {
  if (zone == null) return Duration.zero;
  if (zone.startsWith('+') || zone.startsWith('-')) {
    final sign = zone.startsWith('-') ? -1 : 1;
    return Duration(
      hours: sign * int.parse(zone.substring(1, 3)),
      minutes: sign * int.parse(zone.substring(3, 5)),
    );
  }
  return Duration(hours: _zones[zone.toUpperCase()] ?? 0);
}
