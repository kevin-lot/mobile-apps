/// Podcasting 2.0 chapters files: `<podcast:chapters type="application/json+chapters">`.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

import '../models/addresses.dart';
import '../models/chapter.dart';
import 'podcast_index_client.dart' show PodcastIndexClient;
import 'source_failure.dart';

/// The largest chapters file: a long show with images has about 100 KB.
const maxChaptersFileBytes = 1024 * 1024;

/// Downloads the chapters file of an episode.
abstract interface class ChaptersFileFetcher {
  Future<Result<List<Chapter>, SourceFailure>> fetchChapters(ChaptersUrl url);
}

class ChaptersFileClient implements ChaptersFileFetcher {
  ChaptersFileClient({http.Client? httpClient})
    : _http = httpClient ?? newHttpClient();

  final http.Client _http;

  @override
  Future<Result<List<Chapter>, SourceFailure>> fetchChapters(
    ChaptersUrl url,
  ) async {
    final request = http.Request('GET', url.value)
      ..headers['User-Agent'] = PodcastIndexClient.userAgent;
    switch (await openedOf(_http.send(request))) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final response):
        final body = await answerOf(response.bytesUpTo(maxChaptersFileBytes));
        return body
            .mapFailure<SourceFailure>(AnswerNotRead.new)
            .map(
              (bytes) =>
                  parseChaptersFile(utf8.decode(bytes, allowMalformed: true)),
            );
    }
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
