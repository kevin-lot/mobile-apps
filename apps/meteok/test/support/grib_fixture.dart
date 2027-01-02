/// GRIB2 grids of temperatures, for the tests.
library;

import 'dart:typed_data';

/// A grid of [columns] × [rows] cells of [step]°, in 8 bits over 273.15 K.
/// With [known], a bitmap: [packed] has the values of the known cells only.
Uint8List gribGrid({
  int columns = 2,
  List<bool>? known,
  double north = 45,
  List<int>? packed,
  int rows = 2,
  int scan = 0,
  double step = 0.5,
  double west = -1,
}) {
  final values = packed ?? List.filled(columns * rows, 12);
  ByteData section({
    required int length,
    required int number,
  }) {
    return ByteData(length)
      ..setUint32(0, length)
      ..setUint8(4, number);
  }

  int degrees(double value) {
    return value < 0 ? 0x80000000 | (-value * 1e6).round() : (value * 1e6).round();
  }

  final grid = section(length: 72, number: 3)
    ..setUint32(30, columns)
    ..setUint32(34, rows)
    ..setUint32(46, degrees(north))
    ..setUint32(50, degrees(west))
    ..setUint32(63, (step * 1e6).round())
    ..setUint32(67, (step * 1e6).round())
    ..setUint8(71, scan);
  final packing = section(length: 21, number: 5)
    ..setUint32(5, values.length)
    ..setFloat32(11, 273.15)
    ..setUint8(19, 8);
  final bitmap = section(
    length: 6 + ((known?.length ?? 0) + 7) ~/ 8,
    number: 6,
  )..setUint8(5, known == null ? 255 : 0);
  for (final (i, isKnown) in (known ?? const <bool>[]).indexed) {
    if (isKnown) {
      bitmap.setUint8(
        6 + i ~/ 8,
        bitmap.getUint8(6 + i ~/ 8) | 0x80 >> i % 8,
      );
    }
  }
  final data = section(length: 5 + values.length, number: 7);
  for (final (i, value) in values.indexed) {
    data.setUint8(5 + i, value);
  }
  final body = [
    for (final part in [grid, packing, bitmap, data]) ...part.buffer.asUint8List(),
  ];
  return Uint8List.fromList([
    ...'GRIB'.codeUnits,
    0,
    0,
    0,
    2,
    ...List.filled(8, 0),
    ...body,
    ...'7777'.codeUnits,
  ]);
}
