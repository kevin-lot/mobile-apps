/// The sources of the rain: how long the app waits for them, and their
/// problems.
library;

import 'package:http/http.dart' as http;
import 'package:shared_http/http_client.dart';

/// The longest wait for an answer, with its new tries.
const sourceTimeout = Duration(seconds: 20);

/// The user has not entered the key of the API portal: no data of AROME.
class NoPortalKey implements Exception {
  const NoPortalKey();
}

/// The user has not entered the key of Rainbow: there is no forecast.
class NoRainbowKey implements Exception {
  const NoRainbowKey();
}

/// The source has no forecast at this place.
class NoRainForecastHere implements Exception {
  const NoRainForecastHere();
}

/// An answer of a source that is not its data.
class SourceError implements Exception {
  const SourceError(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'SourceError: HTTP $statusCode';
}

/// No answer from the source: no network, or its server is down.
class SourceUnreachable implements Exception {
  const SourceUnreachable();
}

/// [client] for a source whose server closes some connections: a new try
/// gets the answer. All the tries end after [sourceTimeout].
http.Client sourceClient(http.Client client) =>
    wholeAnswers(retryingClient(client));

/// [client], with whole answers that come before [sourceTimeout].
http.Client wholeAnswers(http.Client client) =>
    WholeAnswerClient(client, timeout: sourceTimeout);
