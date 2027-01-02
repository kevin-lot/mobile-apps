import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/rain/rain_forecast.dart';
import 'package:meteok/src/ui/rain_colors.dart';
import 'package:shared_testing/support/image_bytes.dart';

/// The color of the pixel at [x] and [y].
typedef _Pixels = Color Function(int x, int y);

/// The legend of AROME, and the middle of each step in dBZ.
const _arome = [
  RainColor(
    color: Color(0xFF4B0097),
    dbz: Reflectivity(12),
  ),
  RainColor(
    color: Color(0xFF2313C3),
    dbz: Reflectivity(18),
  ),
  RainColor(
    color: Color(0xFF0737E7),
    dbz: Reflectivity(22),
  ),
  RainColor(
    color: Color(0xFF0063FB),
    dbz: Reflectivity(26),
  ),
  RainColor(
    color: Color(0xFF0797FB),
    dbz: Reflectivity(30),
  ),
  RainColor(
    color: Color(0xFF23C3E7),
    dbz: Reflectivity(34),
  ),
  RainColor(
    color: Color(0xFF4BE7C3),
    dbz: Reflectivity(38),
  ),
  RainColor(
    color: Color(0xFF7BFB97),
    dbz: Reflectivity(42),
  ),
  RainColor(
    color: Color(0xFFAFFB63),
    dbz: Reflectivity(46),
  ),
  RainColor(
    color: Color(0xFFD7E737),
    dbz: Reflectivity(50),
  ),
  RainColor(
    color: Color(0xFFF3C313),
    dbz: Reflectivity(54),
  ),
];

const _side = 16;

final _aromeFormat = AromeFormat(north: Latitude(50), south: Latitude(40));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ui.FragmentProgram program;
  setUpAll(() async => program = await loadRainProgram());

  test(
    'mm/h and dBZ: the law of Marshall and Palmer, in the two ways',
    () {
      // Z = 200 R^1.6: 1 mm/h is 23 dBZ.
      expect(
        rainDbz(const RainRate(1)).value,
        closeTo(23.01, 0.01),
      );
      for (final rate in <double>[0.1, 1, 7.6, 30]) {
        expect(
          rainRate(rainDbz(RainRate(rate))).value,
          closeTo(rate, 1e-9),
        );
      }
    },
  );

  test(
    'the bars of a level have the color of its rain on the map',
    () {
      expect(
        rainLevelColor(RainLevel.light),
        rainColor(rainDbz(const RainRate(0.5))),
      );
      expect(
        rainLevelColor(RainLevel.moderate),
        rainColor(rainDbz(const RainRate(4.4))),
      );
      expect(
        rainLevelColor(RainLevel.heavy),
        rainColor(rainDbz(const RainRate(15))),
      );
      // Blue, then yellow and orange, then red to purple, as on the map.
      final hues = [
        for (final level in RainLevel.values)
          if (level.isWet) HSVColor.fromColor(rainLevelColor(level)).hue,
      ];
      expect(hues[0], inInclusiveRange(180, 260));
      expect(hues[1], inInclusiveRange(20, 60));
      expect(
        hues[2],
        anyOf(lessThan(20), greaterThan(300)),
      );
    },
  );

  test(
    'each color of the palette at its dBZ, a mix between',
    () {
      for (final RainColor(:color, :dbz) in rainPalette) {
        expect(rainColor(dbz), color);
      }
      expect(
        rainColor(const Reflectivity(0)),
        rainPalette.first.color,
      );
      expect(
        rainColor(const Reflectivity(60)),
        rainPalette.last.color,
      );
    },
  );

  /// The pixels of the rain of an image that [draw] makes.
  Future<_Pixels> paint(
    RainImageFormat format,
    void Function(Canvas) draw, {
    double opacity = 1,
    Rect? zone,
  }) async {
    final source = ui.PictureRecorder();
    draw(Canvas(source));
    final image = await source.endRecording().toImage(_side, _side);
    final target = ui.PictureRecorder();
    RainPainter(
      format: format,
      image: image,
      opacity: opacity,
      program: program,
      zone: zone,
    ).paint(
      Canvas(target),
      const Size.square(_side * 1.0),
    );
    final drawn = await target.endRecording().toImage(_side, _side);
    final pixels = await drawn.readBytes(format: .rawStraightRgba);
    image.dispose();
    drawn.dispose();
    return (int x, int y) {
      final at = (y * _side + x) * 4;
      return Color.fromARGB(
        pixels.getUint8(at + 3),
        pixels.getUint8(at),
        pixels.getUint8(at + 1),
        pixels.getUint8(at + 2),
      );
    };
  }

  /// The color of the rain of an image with one [color].
  Future<Color> rainOf(
    RainImageFormat format,
    Color color, {
    double opacity = 1,
  }) async {
    final pixel = await paint(
      format,
      (canvas) => canvas.drawColor(color, .src),
      opacity: opacity,
    );
    return pixel(_side ~/ 2, _side ~/ 2);
  }

  /// A pixel of a tile of Rainbow.
  Color raw(
    int dbz, {
    bool snow = false,
  }) {
    final value = dbz + 32 + (snow ? 128 : 0);
    return Color.fromARGB(255, value, value, value);
  }

  void expectColor({
    required Color actual,
    required Color expected,
    String? reason,
  }) {
    for (final (a, b) in [
      (actual.a, expected.a),
      (actual.r, expected.r),
      (actual.g, expected.g),
      (actual.b, expected.b),
    ]) {
      expect(a, closeTo(b, 3 / 255), reason: reason);
    }
  }

  test(
    'a tile of Rainbow has the colors of the palette',
    () async {
      for (final RainColor(:color, :dbz) in rainPalette) {
        expectColor(
          actual: await rainOf(
            const RainbowFormat(),
            raw(dbz.value.round()),
          ),
          expected: color,
          reason: '$dbz dBZ',
        );
      }
      // Stronger than the palette: its last color.
      expectColor(
        actual: await rainOf(const RainbowFormat(), raw(90)),
        expected: rainPalette.last.color,
      );
    },
  );

  test(
    'AROME and Rainbow: one color for one intensity',
    () async {
      for (final RainColor(:color, :dbz) in _arome) {
        final arome = await rainOf(_aromeFormat, color);
        final rainbow = await rainOf(
          const RainbowFormat(),
          raw(dbz.value.round()),
        );
        expectColor(
          actual: arome,
          expected: rainbow,
          reason: '$dbz dBZ',
        );
      }
    },
  );

  test(
    'the snow has the color of its intensity',
    () async {
      final snow = await rainOf(
        const RainbowFormat(),
        raw(24, snow: true),
      );
      final rain = await rainOf(const RainbowFormat(), raw(24));
      expectColor(actual: snow, expected: rain);
    },
  );

  test(
    'no rain and no data are transparent',
    () async {
      const clear = Color(0x00000000);
      for (final value in [-32, -20, 0, 7]) {
        expectColor(
          actual: await rainOf(const RainbowFormat(), raw(value)),
          expected: clear,
          reason: '$value dBZ',
        );
      }
      expectColor(
        actual: await rainOf(const RainbowFormat(), clear),
        expected: clear,
      );
      expectColor(
        actual: await rainOf(_aromeFormat, clear),
        expected: clear,
      );
    },
  );

  test(
    'the base shows under the rain',
    () async {
      final color = await rainOf(
        const RainbowFormat(),
        raw(8),
        opacity: 0.8,
      );
      expectColor(
        actual: color,
        expected: rainPalette.first.color.withValues(alpha: 0.8),
      );
    },
  );

  test(
    'the side of a step of AROME has a color of the palette',
    () async {
      // The server mixes the two colors there.
      final side = Color.lerp(_arome[3].color, _arome[4].color, 0.5) ?? fail('No color');
      final arome = await rainOf(_aromeFormat, side);
      final rainbow = await rainOf(const RainbowFormat(), raw(28));
      expectColor(actual: arome, expected: rainbow);
    },
  );

  test(
    'the side of the rain is the weak color, not a black line',
    () async {
      final pixel = await paint(
        _aromeFormat,
        (canvas) {
          canvas.drawRect(
            const Rect.fromLTWH(0, 0, _side / 2, _side * 1.0),
            Paint()..color = _arome.first.color,
          );
        },
        zone: const Rect.fromLTWH(0, 0, _side * 2, _side * 2),
      );
      final inside = pixel(2, 4);
      for (var x = 0; x < _side; x++) {
        final color = pixel(x, 4);
        if (color.a < 0.1) continue;
        expectColor(
          actual: color.withValues(alpha: 1),
          expected: inside,
          reason: 'x: $x',
        );
      }
    },
  );

  test(
    'a small rain shows on an image larger than its place',
    () async {
      // 4 pixels of the image in one of the screen, and a rain of 1 pixel.
      const zone = Rect.fromLTWH(0, 0, _side / 4, _side / 4);
      for (var column = 0; column < 4; column++) {
        final pixel = await paint(
          const RainbowFormat(),
          (canvas) => canvas
            ..drawColor(raw(-20), .src)
            ..drawRect(
              Rect.fromLTWH(4.0 + column, 0, 1, _side * 1.0),
              Paint()..color = raw(8),
            ),
          zone: zone,
        );
        final rain = [for (var x = 0; x < 4; x++) pixel(x, 1).a];
        expect(
          rain.reduce(math.max),
          greaterThan(0),
          reason: '$column',
        );
      }
    },
  );

  test(
    'an image out of the map draws nothing',
    () async {
      for (final zone in [
        const Rect.fromLTWH(_side * 2, 0, 8, 8),
        const Rect.fromLTWH(-20, -20, 8, 8),
        const Rect.fromLTWH(4, _side * 2, 8, 8),
      ]) {
        final pixel = await paint(
          const RainbowFormat(),
          (canvas) => canvas.drawColor(raw(30), .src),
          zone: zone,
        );
        for (var i = 0; i < _side * _side; i++) {
          expect(
            pixel(i % _side, i ~/ _side).a,
            0,
            reason: '$zone',
          );
        }
      }
    },
  );

  test(
    'a painter draws again only after a change',
    () async {
      Future<ui.Image> image() async {
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawColor(raw(20), .src);
        final image = await recorder.endRecording().toImage(1, 1);
        addTearDown(image.dispose);
        return image;
      }

      final first = await image();
      final second = await image();
      RainPainter painter({
        ui.Image? image,
        double opacity = 1,
        double pixelRatio = 1,
        double south = 40,
        double width = 10,
      }) {
        return RainPainter(
          format: AromeFormat(
            north: Latitude(50),
            south: Latitude(south),
          ),
          image: image ?? first,
          opacity: opacity,
          pixelRatio: pixelRatio,
          program: program,
          zone: Rect.fromLTWH(0, 0, width, 10),
        );
      }

      final old = painter();
      expect(painter().shouldRepaint(old), isFalse);
      for (final changed in [
        painter(image: second),
        painter(opacity: 0.5),
        painter(pixelRatio: 2),
        painter(south: 41),
        painter(width: 11),
      ]) {
        expect(changed.shouldRepaint(old), isTrue);
      }
    },
  );
}
