/// The access of the user to Podcast Index. The user enters it in the settings
/// (`PodcastIndexKeyStore`): no secret is in the app.
library;

/// The key that goes in a header of each request.
final class PodcastIndexKey {
  const PodcastIndexKey._(this.value);

  final String value;

  /// Without the spaces around it. Null when nothing stays.
  static PodcastIndexKey? tryParse(String? text) {
    return switch (text?.trim()) {
      null || '' => null,
      final value => PodcastIndexKey._(value),
    };
  }

  /// Never the value: a log or an error can show this text.
  @override
  String toString() {
    return 'PodcastIndexKey(hidden)';
  }
}

/// The secret that signs each request. It is never sent.
final class PodcastIndexSecret {
  const PodcastIndexSecret._(this.value);

  final String value;

  /// Without the spaces around it. Null when nothing stays.
  static PodcastIndexSecret? tryParse(String? text) {
    return switch (text?.trim()) {
      null || '' => null,
      final value => PodcastIndexSecret._(value),
    };
  }

  /// Never the value: a log or an error can show this text.
  @override
  String toString() {
    return 'PodcastIndexSecret(hidden)';
  }
}

/// The key and the secret of the user.
class PodcastIndexCredentials {
  const PodcastIndexCredentials({
    required this.apiKey,
    required this.apiSecret,
  });

  final PodcastIndexKey apiKey;
  final PodcastIndexSecret apiSecret;
}
