/// ID3 tags for the tests.
library;

import 'dart:convert';
import 'dart:typed_data';

/// An ID3v2 tag of [version] (3 or 4), with text [frames] of less than 100
/// characters: there, the sizes are the same in the two versions.
Uint8List id3Tag(
  int version,
  Map<String, String> frames,
) {
  final body = [
    for (final MapEntry(key: id, value: text) in frames.entries) ...[
      ...latin1.encode(id),
      ...[0, 0, 0, text.length + 1, 0, 0, 0],
      ...latin1.encode(text),
    ],
  ];
  return Uint8List.fromList([
    ...latin1.encode('ID3'),
    ...[version, 0, 0, 0, 0, body.length >> 7, body.length & 0x7F],
    ...body,
  ]);
}
