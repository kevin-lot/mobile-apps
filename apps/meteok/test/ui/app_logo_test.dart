import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/app_logo.dart';

void main() {
  test('the launcher icon has the colours and the K of the logo', () {
    Set<String> found(String path, String pattern) =>
        RegExp(pattern)
            .allMatches(File(path).readAsStringSync())
            .map((m) => m[1]!)
            .toSet();

    const logo = 'assets/icon/meteok.svg';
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
    const glyph = 'assets/icon/meteok_foreground.svg';
    expect(found(glyph, uses), found(logo, uses));
    // The size of the drop, from the same one: 0.705 for the safe zone.
    double scale(String path) =>
        double.parse(found(path, r'<g .*scale\(([0-9.]+)\)').single);
    expect(scale(glyph) / scale(logo), moreOrLessEquals(0.705));
  });

  test('the screen of the start follows the light and the dark mode', () {
    const path = 'android/app/src/main/res/drawable/launch_background.xml';
    expect(
      RegExp('android:drawable="([^"]*)"')
          .allMatches(File(path).readAsStringSync())
          .map((match) => match[1]),
      ['?android:colorBackground'],
    );
  });

  test('a build with no flavor is the dev app, beside the official one', () {
    String read(String path) => File(path).readAsStringSync();

    expect(read('pubspec.yaml'), contains('\n  default-flavor: dev\n'));
    // A phone with the two apps needs two ids: the name of the app is not enough.
    final gradle = read('android/app/build.gradle.kts');
    final dev = RegExp(r'create\("dev"\) \{([^}]*)\}').firstMatch(gradle)![1];
    expect(dev, contains('applicationIdSuffix = ".dev"'));
    expect(dev, contains('"Meteok Dev"'));
    final prod = RegExp(r'create\("prod"\) \{([^}]*)\}').firstMatch(gradle)![1];
    expect(prod, isNot(contains('applicationIdSuffix')));
    // The tests run with the default flavor.
    expect(AppLogo.asset, 'assets/icon/meteok_dev.png');
    expect(File(AppLogo.asset).existsSync(), isTrue);
  });

  test('the disc colour is the middle of the icon gradient', () {
    final svg = File('assets/icon/meteok.svg').readAsStringSync();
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
