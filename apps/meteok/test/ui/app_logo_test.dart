import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/app_logo.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:shared_app/app_flavor.dart';
import 'package:shared_testing/image_bytes.dart';
import 'package:shared_testing/real_time.dart';
import 'package:shared_ui/logo_layers.dart';

/// The color of the DEV band.
const _band = Color(0xFFFB8C00);

void main() {
  test(
    'the screen of the start follows the light and the dark mode',
    () {
      const path = 'android/app/src/main/res/drawable/launch_background.xml';
      expect(
        RegExp('android:drawable="([^"]*)"').allMatches(File(path).readAsStringSync()).map((match) => match[1]),
        ['?android:colorBackground'],
      );
    },
  );

  test(
    'a build with no flavor is the dev app, beside the official one',
    () {
      String read(String path) {
        return File(path).readAsStringSync();
      }

      expect(
        read('pubspec.yaml'),
        contains('\n  default-flavor: dev\n'),
      );
      // A phone with the two apps needs two ids: the name of the app is not enough.
      final gradle = read('android/app/build.gradle.kts');
      final dev = _flavorIn(gradle: gradle, name: 'dev');
      expect(
        dev,
        contains('applicationIdSuffix = ".dev"'),
      );
      expect(dev, contains('"Meteok Dev"'));
      final prod = _flavorIn(gradle: gradle, name: 'prod');
      expect(prod, isNotNull);
      expect(
        prod,
        isNot(contains('applicationIdSuffix')),
      );
      // The tests run with the default flavor.
      expect(isDevApp, isTrue);
    },
  );

  testWidgets(
    'the dev logo is the official one, smaller, over the DEV band',
    (
      tester,
    ) async {
      final official = await _render(tester, dev: false);
      final rows = _drawn(official);
      expect(official(4, 60), isNot(_band));

      final dev = await _render(tester, dev: true);
      final devRows = _drawn(dev);
      expect(dev(4, 60), _band);
      // The letters are holes: the E shows the background.
      expect(dev(34, 54), isNot(_band));
      expect(devRows, isNotEmpty);
      expect(devRows.last, lessThan(47));
      expect(
        devRows.last - devRows.first,
        closeTo((rows.last - rows.first) * 0.62, 2),
      );
    },
  );

  test(
    'the launcher icon of the dev app has the insets of its logo',
    () {
      final xml = File('android/app/src/dev/res/drawable/ic_launcher_foreground.xml').readAsStringSync();
      // Without it, the insets of the drawing move the DEV band too.
      expect(
        xml,
        contains('android:paddingMode="stack"'),
      );
      double inset(String side) {
        return int.parse(
              RegExp('android:inset$side="([0-9]+)%"').firstMatch(xml)?[1] ?? fail('No inset for $side'),
            ) /
            100;
      }

      expect(
        LogoLayers.devInsets,
        EdgeInsets.fromLTRB(
          inset('Left'),
          inset('Top'),
          inset('Right'),
          inset('Bottom'),
        ),
      );
    },
  );

  test(
    'the disc colour is the middle of the icon gradient',
    () {
      final svg = File('assets/icon/background.svg').readAsStringSync();
      final stops = RegExp('stop-color="#([0-9A-Fa-f]{6})"')
          .allMatches(svg)
          .map((m) => Color(0xFF000000 | int.parse(m[1] ?? '', radix: 16)))
          .toList();
      expect(stops, hasLength(2));

      final middle = Color.lerp(stops.first, stops.last, 0.5) ?? fail('No color');
      // Near enough that no ring shows around the icon.
      for (final (got, want) in [
        (AppLogo.color.r, middle.r),
        (AppLogo.color.g, middle.g),
        (AppLogo.color.b, middle.b),
      ]) {
        expect(
          got,
          moreOrLessEquals(want, epsilon: 16 / 255),
        );
      }
    },
  );
}

/// The rows of the logo that have a part of the drawing, which is white.
List<int> _drawn(Color Function(int x, int y) pixel) {
  return [
    for (var y = 0; y < 72; y++)
      if ([for (var x = 0; x < 72; x++) pixel(x, y).computeLuminance()].any((light) => light > 0.7)) y,
  ];
}

/// The block of the flavor [name], also with the name on its own line.
String? _flavorIn({
  required String gradle,
  required String name,
}) {
  return RegExp('create\\(\\s*"$name",?\\s*\\) \\{([^}]*)\\}').firstMatch(gradle)?[1];
}

Future<Color Function(int x, int y)> _pixels(
  WidgetTester tester,
  GlobalKey key,
) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  final bytes = await tester.inRealTime(() async => (await boundary.toImage()).readBytes());
  return (int x, int y) {
    final at = (y * 72 + x) * 4;
    return Color.fromARGB(
      bytes.getUint8(at + 3),
      bytes.getUint8(at),
      bytes.getUint8(at + 1),
      bytes.getUint8(at + 2),
    );
  };
}

/// The pixels of the logo, 72 wide: its color at (x, y).
Future<Color Function(int x, int y)> _render(
  WidgetTester tester, {
  required bool dev,
}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      home: Center(
        child: RepaintBoundary(
          key: key,
          child: LogoLayers(dev: dev, label: 'logo', size: 72),
        ),
      ),
      localizationsDelegates: meteokTextsDelegates,
    ),
  );
  var pixel = await _pixels(tester, key);
  // The SVGs load one by one.
  await tester.waitUntil(
    'each layer of the logo shows',
    () async {
      pixel = await _pixels(tester, key);
      return pixel(36, 2).a == 1 && _drawn(pixel).isNotEmpty && (pixel(4, 60) == _band) == dev;
    },
  );
  return pixel;
}
