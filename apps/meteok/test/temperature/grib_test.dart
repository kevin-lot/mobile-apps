import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/temperature/grib.dart';

/// A grid of 2 × 2 cells of 0.5°, from 45° N and 1° W, in 8 bits:
/// 273.15 + [packed] K.
Uint8List grib({List<int> packed = const [0, 10, 20, 30], int scan = 0}) {
  ByteData section(int number, int length) =>
      ByteData(length)
        ..setUint32(0, length)
        ..setUint8(4, number);
  final grid = section(3, 72)
    ..setUint32(30, 2)
    ..setUint32(34, 2)
    ..setUint32(46, 45000000)
    ..setUint32(50, 359000000)
    ..setUint32(63, 500000)
    ..setUint32(67, 500000)
    ..setUint8(71, scan);
  final packing = section(5, 21)
    ..setUint32(5, 4)
    ..setFloat32(11, 273.15)
    ..setUint8(19, 8);
  final bitmap = section(6, 6)..setUint8(5, 255);
  final values = section(7, 5 + packed.length);
  for (final (i, value) in packed.indexed) {
    values.setUint8(5 + i, value);
  }
  final body = [
    for (final part in [grid, packing, bitmap, values])
      ...part.buffer.asUint8List(),
  ];
  return Uint8List.fromList([
    ...'GRIB'.codeUnits, 0, 0, 0, 2, ...List.filled(8, 0), ...body,
    ...'7777'.codeUnits,
  ]);
}

void main() {
  test('reads the temperatures of AROME, in °C', () {
    final bytes = File('test/temperature/small.grib').readAsBytesSync();
    final grid = parseGrib(bytes);
    expect(grid.step, closeTo(0.025, 1e-9));
    expect(grid.columns * grid.rows, grid.celsius.length);
    for (final value in grid.celsius) {
      expect(value, inInclusiveRange(-40, 50));
    }
  });

  test('a grid starts at its north west, west of 0° is negative', () {
    final grid = parseGrib(grib());
    expect(grid.north, 45);
    expect(grid.west, -1);
    expect(grid.south, 44.5);
    expect(grid.east, -0.5);
    expect(grid.at(45, -1), closeTo(0, 1e-4));
    expect(grid.at(45, -0.5), closeTo(10, 1e-4));
    expect(grid.at(44.5, -1), closeTo(20, 1e-4));
    // The nearest cell.
    expect(grid.at(44.6, -0.6), closeTo(30, 1e-4));
  });

  test('out of the grid, no value', () {
    final grid = parseGrib(grib());
    expect(grid.at(46, -1), isNull);
    expect(grid.at(45, 1), isNull);
  });

  test('another format is an error', () {
    expect(() => parseGrib(Uint8List.fromList('<xml/>'.codeUnits)),
        throwsFormatException);
    expect(() => parseGrib(grib(scan: 64)), throwsFormatException);
    final cut = grib();
    expect(() => parseGrib(cut.sublist(0, cut.length - 20)),
        throwsFormatException);
  });
}
