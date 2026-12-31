import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/data/chapters_file.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/chapter.dart';
import 'package:shared_http/http_client.dart';
import 'package:shared_result/testing.dart';

import '../support/fixtures.dart';

final _url = ChaptersUrl(
  Uri.parse(
    'https://example.com/chapters.json',
  ),
);

void main() {
  test(
    'parseChaptersFile keeps the chapters of the table of contents',
    () {
      const json = '''
{
  "version": "1.2.0",
  "chapters": [
    {"startTime": 62.5, "title": "Second"},
    {"startTime": 0, "title": "First", "img": "https://example.com/1.jpg"},
    {"startTime": 30, "title": "Image only", "toc": false},
    {"startTime": 90},
    {"startTime": "120", "title": "Text start"},
    {"startTime": -1, "title": "Before"},
    {"startTime": 1e30, "title": "Far"},
    "not a chapter"
  ]
}''';
      expect(
        parseChaptersFile(json),
        const [
          Chapter(start: Duration.zero, title: 'First'),
          Chapter(
            start: Duration(milliseconds: 62500),
            title: 'Second',
          ),
        ],
      );
    },
  );

  test(
    'parseChaptersFile: garbage gives no chapters',
    () {
      for (final garbage in ['', '{', '[]', '{"chapters": 3}', 'null']) {
        expect(
          parseChaptersFile(garbage),
          isEmpty,
          reason: garbage,
        );
      }
    },
  );

  group(
    'ChaptersFileClient',
    () {
      test(
        'downloads and parses',
        () async {
          final client = ChaptersFileClient(
            httpClient: MockClient(
              (_) async => http.Response(
                '{"chapters": [{"startTime": 0, "title": "Café"}]}',
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              ),
            ),
          );
          expect(
            valueOf(await client.fetchChapters(_url)),
            const [
              Chapter(start: Duration.zero, title: 'Café'),
            ],
          );
        },
      );

      test(
        'reports HTTP errors',
        () async {
          final client = ChaptersFileClient(
            httpClient: MockClient(
              (_) async => http.Response('', 404),
            ),
          );
          expect(
            failureOf(await client.fetchChapters(_url)),
            isStatus(404),
          );
        },
      );

      test(
        'refuses a file too large',
        () async {
          final client = ChaptersFileClient(
            httpClient: MockClient(
              (_) async => http.Response('x' * (maxChaptersFileBytes + 1), 200),
            ),
          );
          expect(
            failureOf(await client.fetchChapters(_url)),
            isA<AnswerNotRead>().having(
              (failure) => failure.cause.message,
              'cause',
              const AnswerTooLarge(maxChaptersFileBytes).message,
            ),
          );
        },
      );
    },
  );
}
