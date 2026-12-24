/// Where a podcast's audio files are served from. See [audioHost].
library;

import '../models/addresses.dart';
import '../models/episode.dart';

/// How many [episodes] a [host] serves.
extension type const HostCount._(({int episodes, String host}) _value) {
  const HostCount({required int episodes, required String host})
    : this._((episodes: episodes, host: host));

  int get episodes => _value.episodes;

  String get host => _value.host;
}

final _audioExtension = RegExp(
  r'\.(mp3|m4a|aac|ogg|opus|wav|flac|mp4)$',
  caseSensitive: false,
);

final _hostName = RegExp(r'^([a-z0-9-]+\.)+[a-z]{2,}$', caseSensitive: false);

/// The host of [audioUrl], without `www.`. Measurement redirects (podtrac,
/// chtbl) carry the real host in their path: it is read there.
String audioHost(AudioUrl audioUrl) {
  var url = audioUrl.value;
  while (true) {
    final segments = url.pathSegments;
    if (segments.isEmpty) break;
    // The last segment is the file name ("a.mp3"), never a host.
    final at = segments
        .take(segments.length - 1)
        .toList()
        .indexWhere(_isHostName);
    if (at < 0) break;
    url = Uri(
      host: segments[at],
      pathSegments: segments.sublist(at + 1),
      scheme: url.scheme,
    );
  }
  return url.host.toLowerCase().replaceFirst(RegExp(r'^www\.'), '');
}

/// The hosts of [episodes]' audio files, the most used first, with how many
/// episodes each serves.
List<HostCount> audioHosts(Iterable<Episode> episodes) {
  final counts = <String, int>{};
  for (final episode in episodes) {
    final host = audioHost(episode.audioUrl);
    if (host.isEmpty) continue;
    counts[host] = (counts[host] ?? 0) + 1;
  }
  final sorted = counts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return [for (final e in sorted) HostCount(episodes: e.value, host: e.key)];
}

/// `media.example.com`, not `redirect.mp3` nor `track`.
bool _isHostName(String segment) =>
    _hostName.hasMatch(segment) && !_audioExtension.hasMatch(segment);
