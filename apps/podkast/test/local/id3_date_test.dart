import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/local/id3_date.dart';

import '../support/id3.dart';

void main() {
  for (final (text, date) in [
    ('2026-11-25', DateTime(2026, 11, 25)),
    ('2026-11-25T18:30:15Z', DateTime(2026, 11, 25, 18, 30, 15)),
    ('2026-11-25 18:30', DateTime(2026, 11, 25, 18, 30)),
    ('20261125', DateTime(2026, 11, 25)),
    ('2026-11', DateTime(2026, 11)),
    ('2026', DateTime(2026)),
    ('2026-13-01', null),
    ('2026-02-30', null),
    ('0000', null),
    ('soon', null),
    ('', null),
  ]) {
    test(
      'the date "$text"',
      () => expect(parseTagDate(text), date),
    );
  }

  for (final (name, version, frames, date) in [
    ('v2.4', 4, {'TDRC': '2026-11-25'}, DateTime(2026, 11, 25)),
    (
      'v2.3: day and month',
      3,
      {'TYER': '2026', 'TDAT': '2511'},
      DateTime(2026, 11, 25),
    ),
    (
      'v2.3: a full date in the year',
      3,
      {'TYER': '2026-11-25'},
      DateTime(2026, 11, 25),
    ),
    (
      'the release first',
      4,
      {'TDRC': '2026-11-20', 'TDRL': '2026-11-25'},
      DateTime(2026, 11, 25),
    ),
    (
      'a full date before a year',
      4,
      {'TDRL': '2026', 'TDRC': '2026-11-25'},
      DateTime(2026, 11, 25),
    ),
    ('a year alone', 3, {'TYER': '2026'}, DateTime(2026)),
    ('no date', 4, {'TIT2': '2026-11-25'}, null),
  ]) {
    test(
      'the tag, $name',
      () {
        expect(
          parseId3Date(id3Tag(version, frames)),
          date,
        );
      },
    );
  }

  test(
    'not a tag: no date',
    () {
      expect(
        parseId3Date(
          Uint8List.fromList(
            utf8.encode('not a tag'),
          ),
        ),
        isNull,
      );
    },
  );
}
