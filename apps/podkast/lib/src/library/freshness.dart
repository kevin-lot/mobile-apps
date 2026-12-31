/// How long the app trusts what it read, for every source: see [isStale].
library;

/// The ages from which a source is read again. A pull does not wait for them.
abstract final class MaxAge {
  static const appleRating = Duration(days: 3);

  /// The podcasts folder and its images: a look at the files, no network.
  static const device = Duration(seconds: 10);

  static const feedAtStart = Duration(hours: 6);
  static const feedOnOpen = Duration(hours: 1);
  static const onlineArtwork = Duration(days: 1);
  static const trending = Duration(hours: 1);
}

/// Whether something read at [readAt] must be read again: never read, or
/// [maxAge] old. A date in the future is old too: the clock was changed.
bool isStale(
  DateTime? readAt,
  Duration maxAge, {
  required DateTime now,
}) {
  if (readAt == null) return true;
  final age = now.difference(readAt);
  return age.isNegative || age >= maxAge;
}
