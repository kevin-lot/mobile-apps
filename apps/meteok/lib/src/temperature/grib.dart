/// The grids of temperatures of AROME, in GRIB2: this file reads the one format
/// that the WCS of Météo-France gives, a regular grid in simple packing.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:shared_result/result.dart';

import '../place.dart';
import '../rain/hourly_forecast.dart';
import '../rain/source_failure.dart';

const _kelvin = 273.15;

/// The temperatures of a zone, in °C, row by row from the north, each row from
/// the west. NaN where the model has no value.
class TemperatureGrid {
  TemperatureGrid({
    required this.celsius,
    required this.columns,
    required this.north,
    required this.step,
    required this.west,
  }) : assert(celsius.length % columns == 0, 'Full rows');

  final Float32List celsius;

  final int columns;

  /// The latitude of the centre of the first row.
  final Latitude north;

  /// The degrees between two cells, the same in the two directions.
  final double step;

  /// The longitude of the centre of the first column.
  final Longitude west;

  Longitude get east {
    return west.moved((columns - 1) * step);
  }

  int get rows {
    return celsius.length ~/ columns;
  }

  Latitude get south {
    return north.moved(-(rows - 1) * step);
  }

  /// The value of the cell nearest to [place]. Null out of the grid, or with no
  /// value.
  Celsius? at(Place place) {
    final row = ((north.value - place.latitude.value) / step).round();
    final column = ((place.longitude.value - west.value) / step).round();
    if (row < 0 || row >= rows || column < 0 || column >= columns) return null;
    final value = celsius[row * columns + column];
    return value.isNaN ? null : Celsius(value);
  }
}

/// Reads the first grid of [bytes].
Result<TemperatureGrid, SourceFailure> parseGrib(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  if (bytes.length < 16 || String.fromCharCodes(bytes, 0, 4) != 'GRIB') {
    return const Err(UnreadableAnswer('Not GRIB'));
  }
  if (bytes[7] != 2) {
    return const Err(UnreadableAnswer('Not GRIB2'));
  }
  final sections = <int, ByteData>{};
  var at = 16;
  while (at + 5 <= bytes.length && String.fromCharCodes(bytes, at, at + 4) != '7777') {
    final length = data.getUint32(at);
    if (length < 5 || at + length > bytes.length) {
      return const Err(UnreadableAnswer('Cut GRIB'));
    }
    sections.putIfAbsent(
      bytes[at + 4],
      () => ByteData.sublistView(bytes, at, at + length),
    );
    at += length;
  }
  final grid = sections[3];
  final packing = sections[5];
  final bitmap = sections[6];
  final values = sections[7];
  if (grid == null || packing == null || bitmap == null || values == null) {
    return const Err(UnreadableAnswer('Missing GRIB section'));
  }
  return _grid(
    bitmap: bitmap,
    grid: grid,
    packing: packing,
    values: values,
  );
}

/// The degrees of the 4 bytes at [offset]: millionths, with a bit of sign.
double _degrees(
  ByteData section,
  int offset,
) {
  final raw = section.getUint32(offset);
  final value = (raw & 0x7FFFFFFF) / 1e6;
  return raw & 0x80000000 == 0 ? value : -value;
}

Result<TemperatureGrid, SourceFailure> _grid({
  required ByteData bitmap,
  required ByteData grid,
  required ByteData packing,
  required ByteData values,
}) {
  // The offsets are the octets of the WMO tables, from 1.
  if (grid.getUint16(12) != 0) {
    return const Err(
      UnreadableAnswer(
        'Not a latitude and longitude grid',
      ),
    );
  }
  if (packing.getUint16(9) != 0) {
    return const Err(UnreadableAnswer('Not simple packing'));
  }
  // 0: a bit for each cell, 1 when it has a value. 255: all have one.
  final bitmapKind = bitmap.getUint8(5);
  if (bitmapKind != 0 && bitmapKind != 255) {
    return const Err(UnreadableAnswer('Another bitmap'));
  }
  final hasBitmap = bitmapKind == 0;
  // From the north, to the east, row by row.
  if (grid.getUint8(71) != 0) {
    return const Err(UnreadableAnswer('Other scan'));
  }
  final columns = grid.getUint32(30);
  final rows = grid.getUint32(34);
  final step = _degrees(grid, 63);
  if (step <= 0 || (step - _degrees(grid, 67)).abs() > 1e-9) {
    return const Err(UnreadableAnswer('Not square cells'));
  }
  final north = Latitude.tryParse(_degrees(grid, 46));
  final start = _degrees(grid, 50);
  // 355 is -5.
  final west = Longitude.tryParse(start > 180 ? start - 360 : start);
  if (north == null || west == null) {
    return const Err(
      UnreadableAnswer(
        'A grid out of the map',
      ),
    );
  }
  final reference = packing.getFloat32(11);
  final binary = _signed(packing.getUint16(15));
  final decimal = _signed(packing.getUint16(17));
  final bits = packing.getUint8(19);
  final count = columns * rows;
  if (hasBitmap && bitmap.lengthInBytes - 6 < (count + 7) ~/ 8) {
    return const Err(UnreadableAnswer('Cut bitmap'));
  }
  bool known(int cell) {
    return !hasBitmap || bitmap.getUint8(6 + (cell >> 3)) >> (7 - (cell & 7)) & 1 == 1;
  }

  var packedCount = 0;
  for (var cell = 0; cell < count; cell++) {
    if (known(cell)) packedCount++;
  }
  if (bits > 32 || values.lengthInBytes - 5 < (packedCount * bits + 7) ~/ 8) {
    return const Err(UnreadableAnswer('Cut values'));
  }
  final scale = math.pow(2, binary).toDouble();
  final divisor = math.pow(10, decimal).toDouble();
  final celsius = Float32List(count);
  var next = 0;
  for (var cell = 0; cell < count; cell++) {
    if (!known(cell)) {
      celsius[cell] = double.nan;
      continue;
    }
    final packed = _packed(bits: bits, index: next, values: values);
    next++;
    celsius[cell] = (reference + packed * scale) / divisor - _kelvin;
  }

  return Ok(
    TemperatureGrid(
      celsius: celsius,
      columns: columns,
      north: north,
      step: step,
      west: west,
    ),
  );
}

/// The [index]th number of [bits] bits after the 5 bytes of the header of
/// [values]. AROME gives 16 bits: they are read at once.
int _packed({
  required int bits,
  required int index,
  required ByteData values,
}) {
  if (bits == 16) return values.getUint16(5 + index * 2);
  var packed = 0;
  for (var bit = 40 + index * bits, end = bit + bits; bit < end; bit++) {
    packed = packed << 1 | values.getUint8(bit >> 3) >> (7 - (bit & 7)) & 1;
  }
  return packed;
}

/// A number of 16 bits with a bit of sign, not in two's complement.
int _signed(int raw) {
  return raw & 0x8000 == 0 ? raw : -(raw & 0x7FFF);
}
