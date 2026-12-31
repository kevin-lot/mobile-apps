import 'package:shared_result/result.dart';

import 'addresses.dart';
import 'byte_size.dart';
import 'chapter.dart';
import 'ids.dart';
import 'stored_copy.dart';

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

  final AudioUrl audioUrl;

  /// Inline in the feed (Podlove Simple Chapters), in the order of their
  /// start.
  final List<Chapter> chapters;

  /// The Podcasting 2.0 chapters file (JSON), read when the episode plays.
  final ChaptersUrl? chaptersUrl;

  final String? description;
  final Duration? duration;

  final EpisodeId guid;

  final ArtworkUrl? imageUrl;
  final Uri? link;
  final String? mimeType;
  final DateTime? publishedAt;
  final ByteSize? sizeInBytes;
  final String title;

  @override
  int get hashCode {
    return guid.hashCode;
  }

  /// From the text of [toJson].
  static Result<Episode, UnreadableCopy> decode(String text) {
    return copyOf(text).andThen(
      (json) => switch (json) {
        {
          'audioUrl': final String url,
          'guid': final String guid,
          'title': final String title,
        } =>
          switch ((AudioUrl.tryParse(url), EpisodeId.tryParse(guid))) {
            (final audioUrl?, final guid?) => Ok(
              Episode(
                audioUrl: audioUrl,
                description: _text(json['description']),
                duration: switch (json['durationMs']) {
                  final int ms => Duration(milliseconds: ms),
                  _ => null,
                },
                guid: guid,
                imageUrl: ArtworkUrl.tryParse(_text(json['imageUrl'])),
                link: _uri(json['link']),
                mimeType: _text(json['mimeType']),
                publishedAt: switch (json['publishedAt']) {
                  final String date => DateTime.tryParse(date),
                  _ => null,
                },
                sizeInBytes: switch (json['sizeInBytes']) {
                  final int size => ByteSize.tryParse(size),
                  _ => null,
                },
                title: title,
              ),
            ),
            _ => const Err(
              UnreadableCopy(
                'Audio with no address, or no identifier',
              ),
            ),
          },
        _ => const Err(UnreadableCopy('Not an episode')),
      },
    );
  }

  /// For storage (database rows).
  Map<String, Object?> toJson() {
    return {
      'guid': guid.value,
      'title': title,
      'audioUrl': audioUrl.toString(),
      'mimeType': ?mimeType,
      'sizeInBytes': ?sizeInBytes?.value,
      'description': ?description,
      'publishedAt': ?publishedAt?.toUtc().toIso8601String(),
      'durationMs': ?duration?.inMilliseconds,
      'imageUrl': ?imageUrl?.toString(),
      'link': ?link?.toString(),
    };
  }

  @override
  String toString() {
    return 'Episode($title, $audioUrl)';
  }

  /// The same episode under another identifier (see `uniqueEpisodes`).
  Episode withGuid(EpisodeId guid) {
    return Episode(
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
  }

  @override
  bool operator ==(Object other) {
    return other is Episode && other.guid == guid;
  }
}

String? _text(Object? value) {
  return value is String ? value : null;
}

Uri? _uri(Object? value) {
  return value is String ? Uri.tryParse(value) : null;
}
