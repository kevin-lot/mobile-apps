import 'chapter.dart';

/// A single podcast episode, read from an RSS `<item>`.
class Episode {
  const Episode({
    required this.audioUrl,
    required this.guid,
    required this.title,
    this.chapters = const [],
    this.chaptersUrl,
    this.description,
    this.duration,
    this.imageUrl,
    this.link,
    this.mimeType,
    this.publishedAt,
    this.sizeInBytes,
  });

  factory Episode.fromJson(Map<String, Object?> json) => Episode(
    audioUrl: Uri.parse(json['audioUrl']! as String),
    description: json['description'] as String?,
    duration: switch (json['durationMs']) {
      final int ms => Duration(milliseconds: ms),
      _ => null,
    },
    guid: json['guid']! as String,
    imageUrl: _uri(json['imageUrl']),
    link: _uri(json['link']),
    mimeType: json['mimeType'] as String?,
    publishedAt: switch (json['publishedAt']) {
      final String date => DateTime.tryParse(date),
      _ => null,
    },
    sizeInBytes: json['sizeInBytes'] as int?,
    title: json['title']! as String,
  );

  final Uri audioUrl;

  /// Inline in the feed (Podlove Simple Chapters), in the order of their
  /// start.
  final List<Chapter> chapters;

  /// The Podcasting 2.0 chapters file (JSON), read when the episode plays.
  final Uri? chaptersUrl;

  final String? description;
  final Duration? duration;

  /// Identifier within the feed: the `<guid>`, or a computed `h1:` one
  /// (see `episodeIdFor`).
  final String guid;

  final Uri? imageUrl;
  final Uri? link;
  final String? mimeType;
  final DateTime? publishedAt;
  final int? sizeInBytes;
  final String title;

  @override
  int get hashCode => guid.hashCode;

  /// For storage (database rows).
  Map<String, Object?> toJson() => {
    'guid': guid,
    'title': title,
    'audioUrl': audioUrl.toString(),
    'mimeType': ?mimeType,
    'sizeInBytes': ?sizeInBytes,
    'description': ?description,
    'publishedAt': ?publishedAt?.toUtc().toIso8601String(),
    'durationMs': ?duration?.inMilliseconds,
    'imageUrl': ?imageUrl?.toString(),
    'link': ?link?.toString(),
  };

  @override
  String toString() => 'Episode($title, $audioUrl)';

  /// The same episode under another identifier (see `uniqueEpisodes`).
  Episode withGuid(String guid) => Episode(
    audioUrl: audioUrl,
    chapters: chapters,
    chaptersUrl: chaptersUrl,
    description: description,
    duration: duration,
    guid: guid,
    imageUrl: imageUrl,
    link: link,
    mimeType: mimeType,
    publishedAt: publishedAt,
    sizeInBytes: sizeInBytes,
    title: title,
  );

  @override
  bool operator ==(Object other) => other is Episode && other.guid == guid;
}

Uri? _uri(Object? value) => value is String ? Uri.tryParse(value) : null;
