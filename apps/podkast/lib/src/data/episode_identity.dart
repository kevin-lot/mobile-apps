/// How an episode is identified within its feed. See design/podkast/architecture.md,
/// "How data is kept".
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/addresses.dart';
import '../models/episode.dart';
import '../models/ids.dart';

/// Prefix of computed identifiers, versioned: a future change of the rule
/// gets a new prefix, so old identifiers can be told apart (and converted).
const computedIdPrefix = 'h1:';

/// Query parameters that only track listeners: dropped before hashing, as
/// some hosts change them on every fetch of the feed.
const _trackingParameters = {'fbclid', 'gclid', 'mc_cid', 'mc_eid', 'ref'};

EpisodeId computedId(AudioUrl audioUrl, DateTime? publishedAt) {
  final source =
      '${normalizeAudioUrl(audioUrl)}|'
      '${publishedAt?.toUtc().toIso8601String() ?? ''}';
  return EpisodeId('$computedIdPrefix${sha1.convert(utf8.encode(source))}');
}

/// The `<guid>`, or `h1:` and a SHA-1 of the audio URL and the date. Not
/// the title: publishers fix typos in titles.
EpisodeId episodeIdFor({
  required AudioUrl audioUrl,
  required String? guid,
  DateTime? publishedAt,
}) {
  return EpisodeId.tryParse(guid?.trim()) ?? computedId(audioUrl, publishedAt);
}

/// Lower-case scheme and host, no fragment, no tracking parameters.
AudioUrl normalizeAudioUrl(AudioUrl audioUrl) {
  final url = audioUrl.value;
  final query = {
    for (final MapEntry(:key, :value) in url.queryParametersAll.entries)
      if (!key.startsWith('utm_') && !_trackingParameters.contains(key))
        key: value,
  };
  // A new Uri, not `replace`: there, a null query means "keep it".
  return AudioUrl(
    Uri(
      host: url.host.toLowerCase(),
      path: url.path,
      port: url.hasPort ? url.port : null,
      queryParameters: query.isEmpty ? null : query,
      scheme: url.scheme.toLowerCase(),
      userInfo: url.userInfo,
    ),
  );
}

/// Makes the identifiers of one feed unique. A duplicate is dropped. A reused
/// `<guid>` gets `#` and the identifier of its file.
List<Episode> uniqueEpisodes(List<Episode> episodes) {
  final audioById = <EpisodeId, AudioUrl>{};
  final result = <Episode>[];
  for (final episode in episodes) {
    final audio = normalizeAudioUrl(episode.audioUrl);
    var id = episode.guid;
    final seenAudio = audioById[id];
    if (seenAudio == audio) continue; // Published twice.
    if (seenAudio != null) {
      final file = computedId(episode.audioUrl, episode.publishedAt);
      id = EpisodeId('${id.value}#${file.value}');
      if (audioById.containsKey(id)) continue;
    }
    audioById[id] = audio;
    result.add(id == episode.guid ? episode : episode.withGuid(id));
  }
  return result;
}
