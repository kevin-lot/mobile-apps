/// The sources of the weather: how long the app waits for them, and why they
/// give no data.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_http/status_code.dart';
import 'package:shared_result/result.dart';

import '../api_key.dart';
import '../key_source.dart';

/// The longest wait for an answer, with its new tries.
const sourceTimeout = Duration(seconds: 20);

/// Why a source gives no data.
sealed class SourceFailure implements Failure {
  const SourceFailure();

  @override
  String toString() {
    return message;
  }
}

/// The source answers with a status that is not its data.
final class BadStatus extends SourceFailure {
  const BadStatus(this.statusCode);

  final StatusCode statusCode;

  @override
  String get message {
    return 'HTTP $statusCode';
  }
}

/// The [source] refuses the key of the user, for all its data or for this one.
final class KeyRefused extends SourceFailure {
  const KeyRefused(this.source);

  final KeySource source;

  @override
  String get message {
    return 'Key refused by ${source.label}';
  }
}

/// The user has not entered the key of [source]: no request is sent.
final class NoKey extends SourceFailure {
  const NoKey(this.source);

  final KeySource source;

  @override
  String get message {
    return 'No key of ${source.label}';
  }
}

/// The source has no forecast at this place.
final class NoRainForecastHere extends SourceFailure {
  const NoRainForecastHere();

  @override
  String get message {
    return 'No rain forecast here';
  }
}

/// No answer from the source: no network, or its server is down.
final class SourceUnreachable extends SourceFailure {
  const SourceUnreachable(this.cause);

  final String cause;

  @override
  String get message {
    return cause;
  }
}

/// The answer has another format than the one that the app reads.
final class UnreadableAnswer extends SourceFailure {
  const UnreadableAnswer(this.message);

  @override
  final String message;
}

/// The body of the [answer] of a source.
Future<Result<Uint8List, SourceFailure>> bodyOf(Future<http.Response> answer) async {
  return switch (await answerOf(answer)) {
    Err(:final failure) => Err(SourceUnreachable(failure.message)),
    Ok(value: http.Response(statusCode: 200, :final bodyBytes)) => Ok(bodyBytes),
    Ok(value: http.Response(:final statusCode)) => Err(BadStatus(StatusCode(statusCode))),
  };
}

/// The body at [address], for the user of [key].
Future<Result<Uint8List, SourceFailure>> bodyWithKey(
  ApiKey key,
  http.Client client,
  Uri address,
) async {
  return switch (await bodyOf(client.get(address, headers: key.headers))) {
    Err(
      failure: BadStatus(
        statusCode: StatusCode.unauthorized || StatusCode.forbidden,
      ),
    ) =>
      Err(KeyRefused(key.source)),
    final body => body,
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

/// [client] for a source whose server closes some connections: a new try
/// gets the answer. All the tries end after [sourceTimeout].
http.Client sourceClient(http.Client client) {
  return wholeAnswers(retryingClient(client));
}

/// [client], with whole answers that come before [sourceTimeout].
http.Client wholeAnswers(http.Client client) {
  return WholeAnswerClient(client, timeout: sourceTimeout);
}
