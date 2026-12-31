import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/local/id3_chapters.dart';
import 'package:podkast/src/local/id3_tag.dart';
import 'package:podkast/src/models/chapter.dart';

const _fixtureChapters = [
  Chapter(start: Duration.zero, title: 'Intro'),
  Chapter(
    start: Duration(seconds: 2),
    title: 'Café talk',
  ),
  Chapter(
    start: Duration(seconds: 5),
    title: 'Outro',
  ),
];

void main() {
  for (final version in ['id3v23', 'id3v24']) {
    test(
      'reads the chapters that ffmpeg writes in $version',
      () async {
        final file = File('test/fixtures/chapters/$version.mp3');
        expect(
          await id3Chapters(file),
          _fixtureChapters,
        );
      },
    );
  }

  test(
    'a file without chapters, or without a tag, has none',
    () async {
      expect(
        await id3Chapters(File('test/fixtures/tagged.mp3')),
        isEmpty,
      );
      expect(
        await id3Chapters(File('test/fixtures/untagged.mp3')),
        isEmpty,
      );
      expect(
        await id3Chapters(File('test/fixtures/missing.mp3')),
        isEmpty,
      );
    },
  );

  test(
    'without a table of contents: every chapter, by start',
    () {
      final tag = _tag(
        3,
        [
          _chap(
            element: 'b',
            startMs: 5000,
            title: 'Second',
          ),
          _chap(element: 'a', startMs: 0, title: 'First'),
        ],
      );
      expect(
        parseId3Chapters(tag),
        const [
          Chapter(start: Duration.zero, title: 'First'),
          Chapter(
            start: Duration(seconds: 5),
            title: 'Second',
          ),
        ],
      );
    },
  );

  test(
    'the top-level table lists the chapters, also through a nested '
    'table',
    () {
      final tag = _tag(
        4,
        [
          _ctoc('top', ['a', 'sub'], topLevel: true),
          _ctoc('sub', ['c'], topLevel: false),
          _chap(
            element: 'a',
            startMs: 0,
            title: 'Listed',
          ),
          _chap(
            element: 'b',
            startMs: 1000,
            title: 'Not listed',
          ),
          _chap(
            element: 'c',
            startMs: 2000,
            title: 'Nested',
          ),
        ],
      );
      expect(
        parseId3Chapters(tag).map((c) => c.title),
        ['Listed', 'Nested'],
      );
    },
  );

  test(
    'tables that list each other do not loop',
    () {
      final tag = _tag(
        3,
        [
          _ctoc('top', ['sub', 'a'], topLevel: true),
          _ctoc('sub', ['top'], topLevel: false),
          _chap(element: 'a', startMs: 0, title: 'Only'),
        ],
      );
      expect(
        parseId3Chapters(tag).map((c) => c.title),
        ['Only'],
      );
    },
  );

  test(
    'a chapter without a title is left out',
    () {
      final untitled = [
        ...latin1.encode('x'), 0, //
        ..._u32(0), ..._u32(1000), ..._u32(0xFFFFFFFF), ..._u32(0xFFFFFFFF),
      ];
      final tag = _tag(
        3,
        [
          _frame(Id3FrameId.chapter, untitled),
          _chap(
            element: 'a',
            startMs: 1000,
            title: 'Titled',
          ),
        ],
      );
      expect(
        parseId3Chapters(tag).map((c) => c.title),
        ['Titled'],
      );
    },
  );

  test(
    'UTF-16 titles: the byte order mark wins over the encoding',
    () {
      List<int> titled(
        String element,
        int startMs,
        List<int> title,
      ) {
        return _frame(
          Id3FrameId.chapter,
          [
            ...latin1.encode(element), 0, //
            ..._u32(startMs), ..._u32(startMs + 1000),
            ..._u32(0xFFFFFFFF), ..._u32(0xFFFFFFFF),
            ..._frame(Id3FrameId.title, title),
          ],
        );
      }

      final tag = _tag(
        3,
        [
          titled('a', 0, [1, 0xFF, 0xFE, 0x41, 0x00]),
          titled('b', 1000, [1, 0xFE, 0xFF, 0x00, 0x42]),
          titled('c', 2000, [2, 0xFF, 0xFE, 0x43, 0x00]),
          titled('d', 3000, [1, 0x44, 0x00]),
          titled('e', 4000, [2, 0x00, 0x45]),
        ],
      );
      expect(
        parseId3Chapters(tag).map((c) => c.title),
        [
          'A',
          'B',
          'C',
          'D',
          'E',
        ],
      );
    },
  );

  test(
    'a version 2.4 tag with a plain frame size, as some writers do',
    () {
      // 200 bytes: plain 00 00 00 C8, not a syncsafe size.
      final cover = _frame(
        const Id3FrameId('APIC'),
        List.filled(200, 0x01),
      );
      final tag = _tag(
        4,
        [
          cover,
          _chap(
            element: 'a',
            startMs: 0,
            title: 'After the cover',
          ),
        ],
      );
      expect(
        parseId3Chapters(tag).map((c) => c.title),
        ['After the cover'],
      );
    },
  );

  test(
    'an unsynchronised version 2.3 tag',
    () {
      // 0xFF in the start time: written as FF 00.
      final chap = _chap(
        element: 'a',
        startMs: 0xFF00,
        title: 'Late',
      );
      final escaped = <int>[];
      for (final byte in chap) {
        escaped.add(byte);
        if (byte == 0xFF) escaped.add(0);
      }
      final tag = _tag(3, [escaped], flags: 0x80);
      expect(
        parseId3Chapters(tag),
        const [
          Chapter(
            start: Duration(milliseconds: 0xFF00),
            title: 'Late',
          ),
        ],
      );
    },
  );

  test(
    'garbage gives no chapters, and no error',
    () {
      final random = Random(7);
      for (var i = 0; i < 2000; i++) {
        final body = [
          for (var j = 0; j < random.nextInt(200); j++) random.nextInt(256),
        ];
        // Real frame names in random bytes reach deeper into the parser.
        if (i.isEven && body.length > 20) {
          body.setRange(
            0,
            4,
            latin1.encode(i % 4 == 0 ? 'CHAP' : 'CTOC'),
          );
        }
        final tag = _tag(random.nextBool() ? 3 : 4, [body]);
        expect(
          () => parseId3Chapters(tag),
          returnsNormally,
        );
      }
    },
  );
}

List<int> _chap({
  required String element,
  required int startMs,
  required String title,
}) {
  return _frame(
    Id3FrameId.chapter,
    [
      ...latin1.encode(element), 0, //
      ..._u32(startMs), ..._u32(startMs + 1000),
      ..._u32(0xFFFFFFFF), ..._u32(0xFFFFFFFF),
      ..._frame(
        Id3FrameId.title,
        [3, ...utf8.encode(title)],
      ),
    ],
  );
}

List<int> _ctoc(
  String element,
  List<String> entries, {
  required bool topLevel,
}) {
  return _frame(
    Id3FrameId.chapterTable,
    [
      ...latin1.encode(element), 0, //
      topLevel ? 0x03 : 0x01,
      entries.length,
      for (final entry in entries) ...[...latin1.encode(entry), 0],
    ],
  );
}

/// A plain size: the same as a syncsafe size below 128 bytes.
List<int> _frame(
  Id3FrameId id,
  List<int> data,
) {
  return [
    ...latin1.encode(id.value),
    ..._u32(data.length),
    0, 0, //
    ...data,
  ];
}

Uint8List _tag(
  int version,
  List<List<int>> frames, {
  int flags = 0,
}) {
  final body = [for (final frame in frames) ...frame];
  final size = body.length;
  return Uint8List.fromList([
    ...latin1.encode('ID3'), version, 0, flags, //
    size >> 21 & 0x7F, size >> 14 & 0x7F, size >> 7 & 0x7F, size & 0x7F,
    ...body,
  ]);
}

List<int> _u32(int value) {
  return [
    value >> 24 & 0xFF,
    value >> 16 & 0xFF,
    value >> 8 & 0xFF,
    value & 0xFF,
  ];
}
