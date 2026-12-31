import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/chapter.dart';

const _chapters = [
  Chapter(
    start: Duration(seconds: 10),
    title: 'One',
  ),
  Chapter(
    start: Duration(seconds: 60),
    title: 'Two',
  ),
];

void main() {
  test(
    'chapterAt: the last chapter started',
    () {
      expect(
        chapterAt(_chapters, Duration.zero),
        isNull,
      );
      expect(
        chapterAt(_chapters, const Duration(seconds: 10)),
        _chapters[0],
      );
      expect(
        chapterAt(_chapters, const Duration(seconds: 59)),
        _chapters[0],
      );
      expect(
        chapterAt(_chapters, const Duration(hours: 2)),
        _chapters[1],
      );
      expect(
        chapterAt(const [], Duration.zero),
        isNull,
      );
    },
  );

  test(
    'encodeChapters and decodeChapters keep the chapters',
    () {
      expect(
        decodeChapters(encodeChapters(_chapters)),
        _chapters,
      );
      expect(
        decodeChapters(encodeChapters(const [])),
        isEmpty,
      );
    },
  );

  test(
    'decodeChapters: garbage gives no chapters',
    () {
      for (final garbage in [null, '', '{', '{}', '[1, {"start": "a"}]']) {
        expect(
          decodeChapters(garbage),
          isEmpty,
          reason: garbage,
        );
      }
    },
  );

  test(
    'sortedChapters: by start, without untitled ones or duplicates',
    () {
      expect(
        sortedChapters([
          Chapter(
            start: const Duration(seconds: 60),
            title: ' Two ',
          ),
          Chapter(
            start: const Duration(seconds: 10),
            title: 'One',
          ),
          Chapter(
            start: const Duration(seconds: 10),
            title: 'Same start',
          ),
          Chapter(
            start: const Duration(seconds: 20),
            title: '',
          ),
          Chapter(
            start: const Duration(seconds: -1),
            title: 'Before',
          ),
        ]),
        _chapters,
      );
    },
  );
}
