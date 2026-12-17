/// The problems of the sources of the rain.
library;

/// The longest wait for an answer.
const sourceTimeout = Duration(seconds: 20);

/// The user has not entered the key of Rainbow: there is no forecast.
class NoRainbowKey implements Exception {
  const NoRainbowKey();
}

/// The user has not entered the key of the API portal: no data of AROME.
class NoPortalKey implements Exception {
  const NoPortalKey();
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
