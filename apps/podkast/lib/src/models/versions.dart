/// The versions of what the app keeps a copy of: a server or the phone answers
/// only when the version is a new one.
library;

/// The `ETag` of an answer.
extension type const ETag._(String value) implements Object {
  factory ETag(String value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must not be empty'));
  }

  static ETag? tryParse(String? value) {
    return value == null || value.isEmpty ? null : ETag._(value);
  }
}

/// The version of an image of the phone.
extension type const ImageVersion._(String value) implements Object {
  factory ImageVersion(String value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must not be empty'));
  }

  static ImageVersion? tryParse(String? value) {
    return value == null || value.isEmpty ? null : ImageVersion._(value);
  }
}

/// The `Last-Modified` of an answer, as the server wrote it.
extension type const LastModified._(String value) implements Object {
  factory LastModified(String value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must not be empty'));
  }

  static LastModified? tryParse(String? value) {
    return value == null || value.isEmpty ? null : LastModified._(value);
  }
}
