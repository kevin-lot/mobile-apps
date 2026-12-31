/// The HTTP client of an app: how long it waits, if it tries again, and the
/// size limit of a body. Each app chooses its values.
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:http/retry.dart';
import 'package:shared_result/result.dart';

/// The longest silence of a server, for an app that does not choose its own.
const httpTimeout = Duration(seconds: 30);

/// Why a request gives no whole answer.
sealed class RequestFailure implements Failure {
  const RequestFailure();

  @override
  String toString() {
    return message;
  }
}

/// The body has more than [maxBytes], or more than the server said.
final class AnswerTooLarge extends RequestFailure {
  const AnswerTooLarge(this.maxBytes);

  final int maxBytes;

  @override
  String get message {
    return 'More than $maxBytes bytes';
  }
}

/// No network, a closed connection, a silent server, or a damaged body.
final class NoAnswer extends RequestFailure {
  const NoAnswer(this.cause);

  final String cause;

  @override
  String get message {
    return 'No answer: $cause';
  }
}

/// A body larger than its limit: see [LimitedBody].
class BodyTooLarge implements Exception {
  const BodyTooLarge(
    this.maxBytes,
    this.url,
  );

  final int maxBytes;
  final Uri? url;

  @override
  String toString() {
    return 'BodyTooLarge: more than $maxBytes bytes from $url';
  }
}

/// Stops a request when the server is silent for [timeout]: it
/// would block a refresh or a download for ever.
class TimeoutClient extends http.BaseClient {
  TimeoutClient(
    this._inner, {
    this.timeout = httpTimeout,
  });

  final Duration timeout;
  final http.Client _inner;

  @override
  void close() {
    _inner.close();
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _inner.send(request).timeout(timeout);
    // A compressed body (`Content-Encoding: gzip`) comes uncompressed, but
    // its Content-Length is still the compressed size: unknown.
    final encoding = response.headers['content-encoding'] ?? 'identity';
    final body = response.stream.timeout(
      timeout,
      onTimeout: (sink) {
        // The stream of a body has no other way to tell a failure.
        sink.addError(
          // ignore: hardening/throw_only_error
          TimeoutException(
            'No data for $timeout',
            timeout,
          ),
        );
        sink.close();
      },
    );
    return http.StreamedResponse(
      body,
      response.statusCode,
      contentLength: encoding == 'identity' ? response.contentLength : null,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
      request: response.request,
    );
  }
}

/// Stops a request whose whole answer is not there after [timeout]. For a
/// small answer, not for a download: the body stays in memory.
class WholeAnswerClient extends http.BaseClient {
  WholeAnswerClient(
    this._inner, {
    required this.timeout,
  });

  final Duration timeout;
  final http.Client _inner;

  @override
  void close() {
    _inner.close();
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _answer(request).timeout(timeout);
  }

  Future<http.StreamedResponse> _answer(http.BaseRequest request) async {
    final response = await _inner.send(request);
    final body = await response.stream.toBytes();
    return http.StreamedResponse(
      Stream.value(body),
      response.statusCode,
      contentLength: body.length,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
      request: response.request,
    );
  }
}

/// The body of a response, with a size limit.
extension LimitedBody on http.StreamedResponse {
  /// The whole body, at most [maxBytes] (see [limitedTo]).
  Future<Uint8List> bytesUpTo(int maxBytes) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in limitedTo(maxBytes)) {
      bytes.add(chunk);
    }
    return bytes.takeBytes();
  }

  /// The body, stopped with [BodyTooLarge] past [maxBytes] or past its
  /// `Content-Length`: a server can send more than it said.
  Stream<List<int>> limitedTo(int maxBytes) {
    final length = contentLength;
    final limit = length != null && length < maxBytes ? length : maxBytes;
    var received = 0;
    return stream.transform(
      StreamTransformer.fromHandlers(
        handleData: (chunk, sink) {
          // Stopped: the data that comes before the end is dropped.
          if (received > limit) return;
          received += chunk.length;
          if (received <= limit) return sink.add(chunk);
          // As above: [answerOf] makes a failure of it.
          // ignore: hardening/throw_only_error
          sink.addError(BodyTooLarge(limit, request?.url));
          sink.close();
        },
      ),
    );
  }
}

/// The [answer] of a request, with its body when the caller reads it there. The
/// one place that knows the exceptions of the HTTP libraries.
Future<Result<T, RequestFailure>> answerOf<T>(Future<T> answer) async {
  try {
    return Ok(await answer);
  } on BodyTooLarge catch (error) {
    return Err(AnswerTooLarge(error.maxBytes));
  } on http.ClientException catch (error) {
    return Err(NoAnswer('$error'));
  } on IOException catch (error) {
    return Err(NoAnswer('$error'));
  } on TimeoutException catch (error) {
    return Err(NoAnswer('$error'));
  } on FormatException catch (error) {
    // A compressed body that does not decompress.
    return Err(NoAnswer('$error'));
  }
}

/// A new client. A server that is silent for [timeout], also in the middle of
/// a body, stops the request with a [TimeoutException].
http.Client newHttpClient({Duration timeout = httpTimeout}) {
  return TimeoutClient(
    IOClient(HttpClient()..connectionTimeout = timeout),
    timeout: timeout,
  );
}

/// Tries a request again when its connection closes, or when the server is
/// too busy (503). Not a request that the app stopped.
http.Client retryingClient(http.Client client) {
  return RetryClient(
    client,
    whenError: (error, _) => error is http.ClientException && error is! http.RequestAbortedException,
  );
}
