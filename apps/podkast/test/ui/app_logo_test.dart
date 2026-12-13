/// The app logo and the colours around it.
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/ui/app_logo.dart';

void main() {
  test('the launcher icon has the colours and the K of the logo', () {
    Set<String> found(String path, String pattern) =>
        RegExp(pattern)
            .allMatches(File(path).readAsStringSync())
            .map((m) => m[1]!)
            .toSet();

    const logo = 'assets/icon/podkast.svg';
    const background =
        'android/app/src/main/res/drawable/ic_launcher_background.xml';
    for (final (svg, xml) in [
      ('offset="0" stop-color', 'startColor'),
      ('offset="1" stop-color', 'endColor'),
    ]) {
      final color = found(logo, '$svg="(#[0-9A-F]{6})"');
      expect(color, hasLength(1));
      expect(found(background, '$xml="(#[0-9A-F]{6})"'), color);
    }
    const uses = '<use (.*)/>';
    expect(found(logo, uses), isNotEmpty);
    expect(
      found('assets/icon/podkast_foreground.svg', uses),
      found(logo, uses),
    );
  });

  test('the microphone has the same place in the logo and in the icon', () {
    ({double base, double scale}) glyph(String path) {
      final match = RegExp(
        r'translate\(512 ([0-9.]+)\) scale\(([0-9.]+)\) translate\(-512 -954.2\)',
      ).firstMatch(File(path).readAsStringSync())!;
      return (base: double.parse(match[1]!), scale: double.parse(match[2]!));
    }

    final icon = glyph('assets/icon/podkast_foreground.svg');
    final logo = glyph('assets/icon/podkast.svg');
    // Android shows the 72 dp in the middle of 108.
    expect(logo.scale, moreOrLessEquals(icon.scale * 1.5));
    expect(
      logo.base,
      moreOrLessEquals((icon.base - 512) * 1.5 + 512, epsilon: 0.1),
    );
  });

  testWidgets('the launcher icon has more space at the top', (tester) async {
    const path =
        'android/app/src/main/res/mipmap-mdpi/ic_launcher_foreground.png';
    final rows = (await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(
        File(path).readAsBytesSync(),
      );
      final image = (await codec.getNextFrame()).image;
      final pixels = (await image.toByteData())!;
      return [
        for (var y = 0; y < image.height; y++)
          if ([
            for (var x = 0; x < image.width; x++)
              pixels.getUint8((y * image.width + x) * 4 + 3),
          ].any((alpha) => alpha > 128))
            y,
      ];
    }))!;
    // Android shows the 72 dp in the middle of 108.
    final top = rows.first - 18;
    final bottom = 90 - 1 - rows.last;
    expect(bottom, greaterThanOrEqualTo(8));
    expect(top, greaterThan(bottom));
  });

  test('a build with no flavor is the dev app, beside the official one', () {
    String read(String path) => File(path).readAsStringSync();

    expect(read('pubspec.yaml'), contains('\n  default-flavor: dev\n'));
    // A phone with the two apps needs two ids: the name of the app is not enough.
    final gradle = read('android/app/build.gradle.kts');
    final dev = RegExp(r'create\("dev"\) \{([^}]*)\}').firstMatch(gradle)![1];
    expect(dev, contains('applicationIdSuffix = ".dev"'));
    expect(dev, contains('"Podkast Dev"'));
    final prod = RegExp(r'create\("prod"\) \{([^}]*)\}').firstMatch(gradle)![1];
    expect(prod, isNot(contains('applicationIdSuffix')));
    // The tests run with the default flavor.
    expect(AppLogo.asset, 'assets/icon/podkast_dev.png');
    expect(File(AppLogo.asset).existsSync(), isTrue);
  });

  test('the disc colour is the middle of the icon gradient', () {
    final svg = File('assets/icon/podkast.svg').readAsStringSync();
    final stops = RegExp('stop-color="#([0-9A-Fa-f]{6})"')
        .allMatches(svg)
        .map((m) => Color(0xFF000000 | int.parse(m[1]!, radix: 16)))
        .toList();
    expect(stops, hasLength(2));

    final middle = Color.lerp(stops.first, stops.last, 0.5)!;
    // Near enough that no ring shows around the icon.
    for (final (got, want) in [
      (AppLogo.color.r, middle.r),
      (AppLogo.color.g, middle.g),
      (AppLogo.color.b, middle.b),
    ]) {
      expect(got, moreOrLessEquals(want, epsilon: 16 / 255));
    }
  });
}
