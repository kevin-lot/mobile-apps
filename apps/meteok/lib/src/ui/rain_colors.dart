/// The colors of the rain on the maps: one palette for the two sources, and the
/// shader that puts it on their images.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../place.dart';
import '../rain/rain_forecast.dart';
import 'color_scale.dart';

/// The [color] of a rain of [dbz].
extension type const RainColor._(({Color color, Reflectivity dbz}) _value) {
  const RainColor({
    required Color color,
    required Reflectivity dbz,
  }) : this._((color: color, dbz: dbz));

  Color get color {
    return _value.color;
  }

  Reflectivity get dbz {
    return _value.dbz;
  }
}

/// What a radar sees of a rain, in dBZ.
extension type const Reflectivity(double value) {}

/// The palette of a radar, the weakest rain first. A rain has the color of its
/// intensity in dBZ, between two of them. `shaders/rain.frag` has their number.
const rainPalette = <RainColor>[
  RainColor(
    color: Color(0xFF35C3F0),
    dbz: Reflectivity(8),
  ),
  RainColor(
    color: Color(0xFF1490F5),
    dbz: Reflectivity(16),
  ),
  RainColor(
    color: Color(0xFF0A55E0),
    dbz: Reflectivity(20),
  ),
  RainColor(
    color: Color(0xFF12A150),
    dbz: Reflectivity(24),
  ),
  RainColor(
    color: Color(0xFF35CC35),
    dbz: Reflectivity(28),
  ),
  RainColor(
    color: Color(0xFFFFDD00),
    dbz: Reflectivity(32),
  ),
  RainColor(
    color: Color(0xFFFF9500),
    dbz: Reflectivity(36),
  ),
  RainColor(
    color: Color(0xFFF02A1A),
    dbz: Reflectivity(40),
  ),
  RainColor(
    color: Color(0xFFB0006A),
    dbz: Reflectivity(44),
  ),
];

/// The colors of [rainPalette] at their dBZ, for [colorAt].
final rainStops = [
  for (final RainColor(:color, :dbz) in rainPalette) ColorStop(color: color, value: dbz.value),
];

/// How an image gives its rain, and the place of its rows.
sealed class RainImageFormat {
  const RainImageFormat();
}

/// An image of AROME: the colors of Météo-France, in EPSG:4326 from [north] to
/// [south].
final class AromeFormat extends RainImageFormat {
  const AromeFormat({
    required this.north,
    required this.south,
  });

  final Latitude north;

  final Latitude south;

  @override
  int get hashCode {
    return Object.hash(north, south);
  }

  @override
  bool operator ==(Object other) {
    return other is AromeFormat && north == other.north && south == other.south;
  }
}

/// A tile of Rainbow: raw values (`dbz_u8`), in the grid of the map.
final class RainbowFormat extends RainImageFormat {
  const RainbowFormat();
}

/// Draws the rain of [image] in [zone], in the colors of [rainPalette].
class RainPainter extends CustomPainter {
  const RainPainter({
    required this.format,
    required this.image,
    required this.opacity,
    required this.program,
    this.pixelRatio = 1,
    this.zone,
  });

  final RainImageFormat format;

  final ui.Image image;

  final double opacity;

  /// The one of the screen. An image larger than its place needs it.
  final double pixelRatio;

  /// From [loadRainProgram].
  final ui.FragmentProgram program;

  /// The place of the full image. Null for all the canvas.
  final Rect? zone;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final zone = this.zone ?? Offset.zero & size;
    final shown = zone.intersect(Offset.zero & size);
    // The old image of a place that is far: its borders are not a rain.
    if (shown.isEmpty) return;
    final (arome, north, south) = switch (format) {
      AromeFormat(:final north, :final south) => (
        1.0,
        _radians(north),
        _radians(south),
      ),
      RainbowFormat() => (0.0, 0.0, 0.0),
    };
    // In the order of the uniforms of the shader.
    final values = [
      ...[zone.left, zone.top, zone.width, zone.height],
      ...[image.width * 1.0, image.height * 1.0],
      arome,
      ...[north, south],
      opacity,
      pixelRatio,
      for (final RainColor(:color, :dbz) in rainPalette) ...[
        color.r,
        color.g,
        color.b,
        dbz.value,
      ],
    ];
    final shader = program.fragmentShader()..setImageSampler(0, image);
    for (final (index, value) in values.indexed) {
      shader.setFloat(index, value);
    }
    canvas.drawRect(shown, Paint()..shader = shader);
    shader.dispose();
  }

  @override
  bool shouldRepaint(RainPainter old) {
    return format != old.format ||
        image != old.image ||
        opacity != old.opacity ||
        pixelRatio != old.pixelRatio ||
        program != old.program ||
        zone != old.zone;
  }
}

/// The shader of the rain, for [RainPainter].
Future<ui.FragmentProgram> loadRainProgram() {
  return ui.FragmentProgram.fromAsset('shaders/rain.frag');
}

/// The color of [dbz] on the maps, between the colors of [rainPalette].
Color rainColor(Reflectivity dbz) {
  return colorAt(rainStops, dbz.value);
}

/// The dBZ of a rain of [rate], by the law of Marshall and Palmer.
Reflectivity rainDbz(RainRate rate) {
  return Reflectivity(10 * math.log(200 * math.pow(rate.value, 1.6)) / math.ln10);
}

/// The color of the bars of [level]: the one of the map for a rain in the
/// middle of the level.
Color rainLevelColor(RainLevel level) {
  return rainColor(
    rainDbz(
      switch (level) {
        RainLevel.dry => const RainRate(0.1),
        RainLevel.heavy => const RainRate(15),
        RainLevel.light => const RainRate(0.5),
        RainLevel.moderate => const RainRate(4.4),
      },
    ),
  );
}

/// The rain of [dbz], by the law of Marshall and Palmer: Z = 200 R^1.6.
RainRate rainRate(Reflectivity dbz) {
  return RainRate(
    math
        .pow(
          math.pow(10, dbz.value / 10) / 200,
          1 / 1.6,
        )
        .toDouble(),
  );
}

double _radians(Latitude latitude) {
  return latitude.value * math.pi / 180;
}
