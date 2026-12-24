/// Podcasting 2.0 chapters files: `<podcast:chapters type="application/json+chapters">`.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';

import '../models/chapter.dart';
import 'podcast_index_client.dart' show PodcastIndexClient;

/// The largest chapters file: a long show with images has about 100 KB.
const maxChaptersFileBytes = 1024 * 1024;

/// Downloads the chapters file of an episode.
abstract interface class ChaptersFileFetcher {
  /// Throws on a network error, an HTTP error or a body too large.
  Future<List<Chapter>> fetchChapters(Uri url);
}

class ChaptersFileClient implements ChaptersFileFetcher {
  ChaptersFileClient({http.Client? httpClient})
    : _http = httpClient ?? newHttpClient();

  final http.Client _http;

  @override
  Future<List<Chapter>> fetchChapters(Uri url) async {
    final request = http.Request('GET', url)
      ..headers['User-Agent'] = PodcastIndexClient.userAgent;
    final response = await _http.send(request);
    if (response.statusCode != 200) {
      await response.stream.listen(null).cancel();
      throw http.ClientException(
        'Could not load chapters (${response.statusCode})',
        url,
      );
    }
    final bytes = await response.bytesUpTo(maxChaptersFileBytes);
    return parseChaptersFile(utf8.decode(bytes, allowMalformed: true));
  }
}

/// The chapters of a chapters file. A chapter with `"toc": false` only
/// changes the image: it is not a chapter to show. Empty for garbage.
List<Chapter> parseChaptersFile(String json) {
  final Object? file;
  try {
    file = jsonDecode(json);
  } on FormatException {
    return const [];
  }
  if (file case {'chapters': final List<Object?> chapters}) {
    return sortedChapters([for (final item in chapters) ?_chapterOf(item)]);
  }
  return const [];
}

Chapter? _chapterOf(Object? item) => switch (item) {
  {'toc': false} => null,
  {'startTime': final num seconds, 'title': final String title}
      when _isStart(seconds) =>
    Chapter(
      start: Duration(milliseconds: (seconds * 1000).round()),
      title: title,
    ),
  _ => null,
};

/// Up to 1000 hours, as for the duration of an episode.
bool _isStart(num seconds) => seconds >= 0 && seconds <= 3600 * 1000;
