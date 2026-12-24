/// The sources of the weather: how long the app waits for them, and why they
/// give no data.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';
import 'package:shared_result/result.dart';

/// The longest wait for an answer, with its new tries.
const sourceTimeout = Duration(seconds: 20);

/// Why a source gives no data.
sealed class SourceFailure implements Failure {
  const SourceFailure();

  @override
  String toString() => message;
}

/// The source answers with a status that is not its data.
final class BadStatus extends SourceFailure {
  const BadStatus(this.statusCode);

  final int statusCode;

  @override
  String get message => 'HTTP $statusCode';
}

/// The user has not entered the key of the API portal: no data of AROME.
final class NoPortalKey extends SourceFailure {
  const NoPortalKey();

  @override
  String get message => 'No key of the API portal';
}

/// The user has not entered the key of Rainbow: there is no forecast.
final class NoRainbowKey extends SourceFailure {
  const NoRainbowKey();

  @override
  String get message => 'No key of Rainbow';
}

/// The source has no forecast at this place.
final class NoRainForecastHere extends SourceFailure {
  const NoRainForecastHere();

  @override
  String get message => 'No rain forecast here';
}

/// No answer from the source: no network, or its server is down.
final class SourceUnreachable extends SourceFailure {
  const SourceUnreachable(this.cause);

  final String cause;

  @override
  String get message => 'No answer: $cause';
}

/// The answer has another format than the one that the app reads.
final class UnreadableAnswer extends SourceFailure {
  const UnreadableAnswer(this.message);

  @override
  final String message;
}

/// The body of the [answer] of a source.
Future<Result<Uint8List, SourceFailure>> bodyOf(
  Future<http.Response> answer,
) async {
  try {
    final response = await answer;
    return response.statusCode == 200
        ? Ok(response.bodyBytes)
        : Err(BadStatus(response.statusCode));
  } on http.ClientException catch (error) {
    return Err(SourceUnreachable('$error'));
  } on IOException catch (error) {
    return Err(SourceUnreachable('$error'));
  } on TimeoutException catch (error) {
    return Err(SourceUnreachable('$error'));
  }
}

Result<Object?, SourceFailure> jsonOf(Uint8List body) {
  try {
    return Ok(jsonDecode(utf8.decode(body)));
  } on FormatException catch (error) {
    return Err(UnreadableAnswer('Not JSON: ${error.message}'));
  }
}

/// [client] for a source whose server closes some connections: a new try
/// gets the answer. All the tries end after [sourceTimeout].
http.Client sourceClient(http.Client client) =>
    wholeAnswers(retryingClient(client));

/// [client], with whole answers that come before [sourceTimeout].
http.Client wholeAnswers(http.Client client) =>
    WholeAnswerClient(client, timeout: sourceTimeout);
