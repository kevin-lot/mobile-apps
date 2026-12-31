import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/local/mp3_duration.dart';

void main() {
  const eight = Duration(seconds: 8);
  final cases = {
    // LAME "Info" frame encoded at 56 kbit/s before 32 kbit/s audio.
    'cbr32_info': eight,
    'mpeg2_cbr32_info': eight,
    'cbr48_id3v24': eight,
    'mpeg25_cbr8': eight,
    // No frame count: computed from the bitrate, minus the ID3v1 tag.
    'cbr128_no_info_id3v1': const Duration(seconds: 4),
    'vbr': eight,
  };

  for (final MapEntry(key: name, value: expected) in cases.entries) {
    test(
      '$name lasts ${expected.inSeconds} s',
      () {
        final file = File('test/fixtures/durations/$name.mp3');
        // Without an Info header there is no LAME gap to subtract.
        final tolerance = name.contains('no_info') ? 60 : 5;
        expect(
          mp3Duration(file),
          _about(expected, toleranceMs: tolerance),
        );
      },
    );
  }

  test(
    'tagged fixtures with an embedded cover',
    () {
      expect(
        mp3Duration(File('test/fixtures/tagged.mp3')),
        _about(const Duration(seconds: 3)),
      );
    },
  );

  test(
    'returns null for files without MPEG audio',
    () {
      final temp = Directory.systemTemp.createTempSync('podkast_mp3_');
      addTearDown(() => temp.deleteSync(recursive: true));

      final text = File('${temp.path}/notes.mp3')..writeAsStringSync('hello');
      expect(mp3Duration(text), isNull);
      final empty = File('${temp.path}/empty.mp3')..createSync();
      expect(mp3Duration(empty), isNull);
      expect(
        mp3Duration(File('${temp.path}/missing.mp3')),
        isNull,
      );
    },
  );

  // The fixtures are all from ffmpeg: these cover the other headers.
  group(
    'synthetic MPEG-2 Layer III files',
    () {
      late Directory temp;
      setUp(() => temp = Directory.systemTemp.createTempSync('podkast_mp3_'));
      tearDown(() => temp.deleteSync(recursive: true));

      test(
        'stereo: the Xing header is after 17 bytes of side information',
        () {
          final xing = [..._ascii('Xing'), ..._u32(0x1), ..._u32(1000)];
          final file = _synthetic(temp, xing, at: 4 + 17, mono: false);
          expect(
            mp3Duration(file),
            _about(_length(1000 * 576)),
          );
        },
      );

      test(
        'mono: the Xing header is after 9 bytes of side information',
        () {
          final xing = [..._ascii('Xing'), ..._u32(0x1), ..._u32(1000)];
          final file = _synthetic(temp, xing, at: 4 + 9, mono: true);
          expect(
            mp3Duration(file),
            _about(_length(1000 * 576)),
          );
        },
      );

      // Delay 576 and padding 1000: 0x240 and 0x3E8, as 12 bits each.
      for (final (encoder, gap) in [
        ('LAME', 1576),
        ('Lavc', 1576),
        ('Lavf', 1576),
        ('Xxxx', 0),
      ]) {
        test(
          'a $encoder extension: $gap samples of gap',
          () {
            final tag = [
              ..._ascii('Info'), ..._u32(0x1), ..._u32(1000), //
              ..._ascii(encoder), ...List.filled(17, 0), 0x24, 0x03, 0xE8,
            ];
            final file = _synthetic(temp, tag, at: 4 + 17, mono: false);
            expect(
              mp3Duration(file),
              _about(_length(1000 * 576 - gap)),
            );
          },
        );
      }

      test(
        'a VBRI header, 32 bytes after the frame header',
        () {
          final vbri = [..._ascii('VBRI'), ...List.filled(10, 0), ..._u32(1000)];
          final file = _synthetic(temp, vbri, at: 4 + 32, mono: false);
          expect(
            mp3Duration(file),
            _about(_length(1000 * 576)),
          );
        },
      );
    },
  );
}

/// Files with a LAME header are exact to the sample; without one, the
/// encoder's padding (up to one frame plus the delay) is included.
Matcher _about(
  Duration expected, {
  int toleranceMs = 5,
}) {
  return isA<Duration>().having(
    (d) => (d - expected).inMilliseconds.abs(),
    'distance from $expected in ms',
    lessThanOrEqualTo(toleranceMs),
  );
}

List<int> _ascii(String text) {
  return text.codeUnits;
}

/// The length of [samples] at the 22050 Hz of [_synthetic].
Duration _length(int samples) {
  return Duration(microseconds: (samples / 22050 * 1e6).round());
}

/// Four frames of MPEG-2 Layer III at 64 kbit/s and 22050 Hz: 208 bytes
/// each. The first frame has [tag] at [at].
File _synthetic(
  Directory dir,
  List<int> tag, {
  required int at,
  required bool mono,
}) {
  // No CRC; bitrate index 8; channel mode 3 is mono, 0 is stereo.
  final header = [0xFF, 0xF3, 0x80, mono ? 0xC0 : 0x00];
  List<int> frame() {
    return [...header, ...List.filled(208 - 4, 0)];
  }

  final first = frame()..setRange(at, at + tag.length, tag);
  return File('${dir.path}/synthetic.mp3')..writeAsBytesSync([...first, for (var i = 0; i < 3; i++) ...frame()]);
}

List<int> _u32(int value) {
  return [
    value >> 24 & 0xFF,
    value >> 16 & 0xFF,
    value >> 8 & 0xFF,
    value & 0xFF,
  ];
}
