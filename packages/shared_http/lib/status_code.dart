/// The status of an HTTP answer: see [StatusCode].
library;

/// The code of the status of an HTTP answer. It has 3 digits: `dart:io` refuses
/// an answer with another one.
extension type const StatusCode._(int value) {
  factory StatusCode(int value) {
    if (value < 100 || value > 999) {
      throw ArgumentError.value(value, 'value', 'must have 3 digits');
    }
    return StatusCode._(value);
  }

  static const forbidden = StatusCode._(403);
  static const notFound = StatusCode._(404);
  static const notModified = StatusCode._(304);
  static const ok = StatusCode._(200);
  static const tooManyRequests = StatusCode._(429);
  static const unauthorized = StatusCode._(401);
}
