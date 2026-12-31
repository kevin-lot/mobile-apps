import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/stored_copy.dart';
import 'package:shared_result/testing.dart';

void main() {
  test(
    'decode reads the image and the link when they are text',
    () {
      final episode = _decoded({
        'audioUrl': 'https://x/a.mp3',
        'guid': 'g',
        'imageUrl': 'https://x/art.png',
        'link': 'https://x/page',
        'title': 'T',
      });
      expect(
        episode.imageUrl,
        Uri.parse('https://x/art.png'),
      );
      expect(
        episode.link,
        Uri.parse('https://x/page'),
      );
    },
  );

  test(
    'decode: no image or link when absent or not text',
    () {
      final absent = _decoded({
        'audioUrl': 'https://x/a.mp3',
        'guid': 'g',
        'title': 'T',
      });
      expect(absent.imageUrl, isNull);
      expect(absent.link, isNull);
      final wrong = _decoded({
        'audioUrl': 'https://x/a.mp3',
        'guid': 'g',
        'imageUrl': 1,
        'link': 2,
        'title': 'T',
      });
      expect(wrong.imageUrl, isNull);
      expect(wrong.link, isNull);
    },
  );

  test(
    'decode: a broken copy is a failure',
    () {
      for (final broken in ['', '{', '[]', '{}', '{"audioUrl": 1}']) {
        expect(
          failureOf(Episode.decode(broken)),
          isA<UnreadableCopy>(),
          reason: broken,
        );
      }
    },
  );
}

Episode _decoded(Map<String, Object?> json) {
  return valueOf(Episode.decode(jsonEncode(json)));
}
