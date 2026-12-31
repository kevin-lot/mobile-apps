/// The servers that the app reads: why they give no data.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';

/// Why a server gives no data.
sealed class SourceFailure implements Failure {
  const SourceFailure();

  @override
  String toString() {
    return message;
  }
}

/// The server sent no whole answer.
final class AnswerNotRead extends SourceFailure {
  const AnswerNotRead(this.cause);

  final RequestFailure cause;

  @override
  String get message {
    return cause.message;
  }
}

/// The server answers with a status that is not its data.
final class BadStatus extends SourceFailure {
  const BadStatus(this.statusCode);

  final StatusCode statusCode;

  @override
  String get message {
    return 'HTTP $statusCode';
  }
}

/// The user has not entered the key of Podcast Index: no request is sent.
final class NoPodcastIndexKey extends SourceFailure {
  const NoPodcastIndexKey();

  @override
  String get message {
    return 'No key of Podcast Index';
  }
}

/// Podcast Index refuses the request, with its [reason] when it gives one.
final class RequestRejected extends SourceFailure {
  const RequestRejected(this.reason);

  final String? reason;

  @override
  String get message {
    return 'Request rejected: $reason';
  }
}

/// The answer has another format than the one that the app reads.
final class UnreadableAnswer extends SourceFailure {
  const UnreadableAnswer(this.message);

  @override
  final String message;
}

/// What the headers of a server tell of its answer.
extension AnswerType on http.BaseResponse {
  /// A page, as a network with a login gives in place of a file.
  bool get isWebPage {
    return (headers['content-type'] ?? '').toLowerCase().startsWith('text/html');
  }
}

/// The body of the [answer] of a server.
Future<Result<Uint8List, SourceFailure>> bodyOf(Future<http.Response> answer) async {
  return switch (await answerOf(answer)) {
    Err(:final failure) => Err(AnswerNotRead(failure)),
    Ok(value: http.Response(statusCode: 200, :final bodyBytes)) => Ok(bodyBytes),
    Ok(value: http.Response(:final statusCode)) => Err(BadStatus(StatusCode(statusCode))),
  };
}

Result<Object?, SourceFailure> jsonOf(Uint8List body) {
  try {
    return Ok(jsonDecode(utf8.decode(body)));
  } on FormatException catch (error) {
    return Err(
      UnreadableAnswer(
        'Not JSON: ${error.message}',
      ),
    );
  }
}

/// The [response] of an open request with the status 200. The body of another
/// one is not read: its connection closes.
Future<Result<http.StreamedResponse, SourceFailure>> openedOf(Future<http.StreamedResponse> response) async {
  switch (await answerOf(response)) {
    case Err(:final failure):
      return Err(AnswerNotRead(failure));
    case Ok(value: final opened) when opened.statusCode == 200:
      return Ok(opened);
    case Ok(value: final opened):
      await opened.stream.listen(null).cancel();
      return Err(BadStatus(StatusCode(opened.statusCode)));
  }
}
