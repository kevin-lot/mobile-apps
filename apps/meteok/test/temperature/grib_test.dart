import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/rain/source_failure.dart';
import 'package:meteok/src/temperature/grib.dart';
import 'package:shared_result/testing.dart';

import '../grib_fixture.dart';

/// A grid of 2 × 2 cells of 0.5°, from 45° N and 359° E (1° W).
Uint8List grib({List<int> packed = const [0, 10, 20, 30], int scan = 0}) =>
    gribGrid(packed: packed, scan: scan, west: 359);

void main() {
  test('reads the temperatures of AROME, in °C', () {
    final bytes = File('test/temperature/small.grib').readAsBytesSync();
    final grid = valueOf(parseGrib(bytes));
    expect(grid.step, closeTo(0.025, 1e-9));
    expect(grid.columns * grid.rows, grid.celsius.length);
    for (final value in grid.celsius) {
      expect(value, inInclusiveRange(-40, 50));
    }
  });

  test('a grid starts at its north west, west of 0° is negative', () {
    final grid = valueOf(parseGrib(grib()));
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
    final grid = valueOf(parseGrib(grib()));
    expect(grid.at(46, -1), isNull);
    expect(grid.at(45, 1), isNull);
  });

  test('another format is an error', () {
    expect(
      failureOf(parseGrib(Uint8List.fromList('<xml/>'.codeUnits))),
      isA<UnreadableAnswer>(),
    );
    expect(failureOf(parseGrib(grib(scan: 64))), isA<UnreadableAnswer>());
    final cut = grib();
    expect(
      failureOf(parseGrib(cut.sublist(0, cut.length - 20))),
      isA<UnreadableAnswer>(),
    );
  });

  test('a cell with no value in the bitmap: none', () {
    final grid = valueOf(
      parseGrib(
        gribGrid(known: [true, false, false, true], packed: [5, 7], west: 359),
      ),
    );
    expect(grid.at(45, -1), closeTo(5, 1e-4));
    expect(grid.at(45, -0.5), isNull);
    expect(grid.celsius[2].isNaN, isTrue);
    expect(grid.at(44.5, -0.5), closeTo(7, 1e-4));
  });
}
