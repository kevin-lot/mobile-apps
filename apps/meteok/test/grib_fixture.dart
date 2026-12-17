/// GRIB2 grids of temperatures, for the tests.
library;

import 'dart:typed_data';

/// A grid of [columns] × [rows] cells of [step]°, from [north] and [west], in
/// 8 bits: 273.15 + the packed value, in K. [packed] has one value for each
/// cell, row by row from the north; [scan] is the scanning mode. With [known],
/// a bitmap: [packed] then has the values of the known cells only.
Uint8List gribGrid({
  List<bool>? known,
  int columns = 2,
  int rows = 2,
  double north = 45,
  double west = -1,
  double step = 0.5,
  List<int>? packed,
  int scan = 0,
}) {
  final values = packed ?? List.filled(columns * rows, 12);
  ByteData section(int number, int length) => ByteData(length)
    ..setUint32(0, length)
    ..setUint8(4, number);
  int degrees(double value) =>
      value < 0 ? 0x80000000 | (-value * 1e6).round() : (value * 1e6).round();
  final grid = section(3, 72)
    ..setUint32(30, columns)
    ..setUint32(34, rows)
    ..setUint32(46, degrees(north))
    ..setUint32(50, degrees(west))
    ..setUint32(63, (step * 1e6).round())
    ..setUint32(67, (step * 1e6).round())
    ..setUint8(71, scan);
  final packing = section(5, 21)
    ..setUint32(5, values.length)
    ..setFloat32(11, 273.15)
    ..setUint8(19, 8);
  final bitmap = section(6, 6 + ((known?.length ?? 0) + 7) ~/ 8)
    ..setUint8(5, known == null ? 255 : 0);
  for (final (i, isKnown) in (known ?? const <bool>[]).indexed) {
    if (isKnown) {
      bitmap.setUint8(6 + i ~/ 8, bitmap.getUint8(6 + i ~/ 8) | 0x80 >> i % 8);
    }
  }
  final data = section(7, 5 + values.length);
  for (final (i, value) in values.indexed) {
    data.setUint8(5 + i, value);
  }
  final body = [
    for (final part in [grid, packing, bitmap, data])
      ...part.buffer.asUint8List(),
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
