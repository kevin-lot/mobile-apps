import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_http/http_client.dart';
import 'package:shared_result/testing.dart';

final _url = Uri.parse('https://example.com/a.mp3');

void main() {
  group(
    'TimeoutClient',
    () {
      const timeout = Duration(milliseconds: 50);

      test(
        'stops a server that never answers',
        () async {
          final silent = MockClient.streaming((request, _) => Completer<http.StreamedResponse>().future);
          final client = TimeoutClient(silent, timeout: timeout);

          await expectLater(
            client.get(_url),
            throwsA(isA<TimeoutException>()),
          );
        },
      );

      test(
        'stops a body that stops sending, and closes it',
        () async {
          final body = StreamController<List<int>>();
          final client = TimeoutClient(_serving(body.stream), timeout: timeout);
          final response = await client.send(http.Request('GET', _url));
          body.add([1, 2]);

          await expectLater(
            response.stream.toList(),
            throwsA(isA<TimeoutException>()),
          );
          expect(body.hasListener, isFalse);
        },
      );

      test(
        'a server that keeps sending is not stopped',
        () async {
          Stream<List<int>> slow() async* {
            for (var i = 0; i < 4; i++) {
              await Future<void>.delayed(const Duration(milliseconds: 20));
              yield [i];
            }
          }

          final client = TimeoutClient(_serving(slow()), timeout: timeout);
          final response = await client.get(_url);
          expect(response.bodyBytes, [0, 1, 2, 3]);
        },
      );
    },
  );

  group(
    'retryingClient',
    () {
      test(
        'a closed connection: a new try gets the answer',
        () async {
          var tries = 0;
          final client = retryingClient(
            MockClient(
              (request) async {
                tries++;
                if (tries == 1) throw http.ClientException('closed');
                return http.Response('ok', 200);
              },
            ),
          );
          expect((await client.get(_url)).body, 'ok');
          expect(tries, 2);
        },
      );

      test(
        'a request that the app stopped is not tried again',
        () async {
          var tries = 0;
          final client = retryingClient(
            MockClient(
              (request) async {
                tries++;
                throw http.RequestAbortedException();
              },
            ),
          );
          await expectLater(
            client.get(_url),
            throwsA(isA<http.RequestAbortedException>()),
          );
          expect(tries, 1);
        },
      );
    },
  );

  group(
    'WholeAnswerClient',
    () {
      const timeout = Duration(milliseconds: 50);

      test(
        'gives the answer as it is',
        () async {
          final client = WholeAnswerClient(
            MockClient((request) async => http.Response('ok', 404, headers: {'etag': 'a'})),
            timeout: timeout,
          );
          final response = await client.get(_url);
          expect(response.body, 'ok');
          expect(response.statusCode, 404);
          expect(response.headers['etag'], 'a');
        },
      );

      test(
        'stops a server that sends too slowly, never silent',
        () async {
          Stream<List<int>> slow() async* {
            for (var i = 0; i < 20; i++) {
              await Future<void>.delayed(const Duration(milliseconds: 20));
              yield [i];
            }
          }

          final client = WholeAnswerClient(_serving(slow()), timeout: timeout);
          await expectLater(
            client.get(_url),
            throwsA(isA<TimeoutException>()),
          );
        },
      );
    },
  );

  group(
    'limitedTo',
    () {
      Future<http.StreamedResponse> respond(
        List<int> bytes, {
        int? contentLength,
      }) {
        return _serving(
          Stream.value(bytes),
          contentLength: contentLength,
        ).send(http.Request('GET', _url));
      }

      test(
        'keeps a body under the limit',
        () async {
          final response = await respond([1, 2, 3], contentLength: 3);
          expect(await response.bytesUpTo(10), [1, 2, 3]);
        },
      );

      test(
        'stops a body past the limit',
        () async {
          final response = await respond([1, 2, 3, 4, 5]);
          await expectLater(
            response.bytesUpTo(4),
            throwsA(isA<BodyTooLarge>().having((e) => e.maxBytes, 'max', 4)),
          );
        },
      );

      test(
        'a compressed body is longer than its Content-Length',
        () async {
          // The client uncompresses gzip: the Content-Length is the size on the
          // wire, smaller than the body read (the feeds of Ausha, Anchor).
          final response = await TimeoutClient(
            MockClient.streaming(
              (request, _) async => http.StreamedResponse(
                Stream.value([1, 2, 3, 4, 5]),
                200,
                contentLength: 3,
                headers: {'content-encoding': 'gzip'},
              ),
            ),
          ).send(http.Request('GET', _url));
          // Unknown, for every reader (the download progress too).
          expect(response.contentLength, isNull);
          expect(
            await response.bytesUpTo(10),
            [1, 2, 3, 4, 5],
          );
        },
      );

      test(
        'stops a server that sends more than it said',
        () async {
          final response = await respond([1, 2, 3, 4, 5], contentLength: 3);
          await expectLater(
            response.bytesUpTo(10),
            throwsA(isA<BodyTooLarge>().having((e) => e.maxBytes, 'max', 3)),
          );
        },
      );
    },
  );

  group(
    'answerOf',
    () {
      test(
        'gives the answer',
        () async {
          expect(
            valueOf(await answerOf(Future.value(1))),
            1,
          );
        },
      );

      for (final error in [
        http.ClientException('closed'),
        const SocketException('offline'),
        TimeoutException('silent'),
        const FormatException('not gzip'),
      ]) {
        test(
          '${error.runtimeType}: no answer',
          () async {
            final answer = answerOf(Future<int>.error(error));
            expect(failureOf(await answer), isA<NoAnswer>());
          },
        );
      }

      test(
        'a body past its limit is too large',
        () async {
          final answer = answerOf(Future<int>.error(BodyTooLarge(3, _url)));
          expect(
            failureOf(await answer),
            isA<AnswerTooLarge>().having((f) => f.maxBytes, 'max', 3),
          );
        },
      );

      test(
        'a bug is not a failure',
        () async {
          final answer = answerOf(Future<int>.error(StateError('a bug')));
          await expectLater(answer, throwsStateError);
        },
      );
    },
  );
}

/// Answers with [body], announcing [contentLength].
http.Client _serving(
  Stream<List<int>> body, {
  int? contentLength,
}) {
  return MockClient.streaming(
    (request, _) async => http.StreamedResponse(body, 200, contentLength: contentLength),
  );
}
