/// The tests of the logo of an app, the same for each app: see [testAppLogo].
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'image_bytes.dart';
import 'real_time.dart';

/// The color of the DEV band.
const _band = Color(0xFFFB8C00);

/// The pixels of a logo.
class DrawnLogo {
  const DrawnLogo._(this._bytes);

  /// The width and the height of the logo.
  static const size = 72;

  final ByteData _bytes;

  /// The rows that have a part of the drawing, which is white.
  List<int> get rows {
    return [
      for (var y = 0; y < size; y++)
        if ([for (var x = 0; x < size; x++) at(x, y).computeLuminance()].any((light) => light > 0.7)) y,
    ];
  }

  Color at(int x, int y) {
    final first = (y * size + x) * 4;
    return Color.fromARGB(
      _bytes.getUint8(first + 3),
      _bytes.getUint8(first),
      _bytes.getUint8(first + 1),
      _bytes.getUint8(first + 2),
    );
  }

  /// Draws [logo], the one of the dev app with [dev].
  static Future<DrawnLogo> draw(
    WidgetTester tester, {
    required bool dev,
    required Widget logo,
  }) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(key: key, child: logo),
        ),
      ),
    );
    var drawn = await _read(tester, key);
    // The SVGs load one by one.
    await tester.waitUntil(
      'each layer of the logo shows',
      () async {
        drawn = await _read(tester, key);
        return drawn.at(36, 2).a == 1 && drawn.rows.isNotEmpty && (drawn.at(4, 60) == _band) == dev;
      },
    );
    return drawn;
  }

  static Future<DrawnLogo> _read(
    WidgetTester tester,
    GlobalKey key,
  ) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    return DrawnLogo._(await tester.inRealTime(() async => (await boundary.toImage()).readBytes()));
  }
}

/// Tests that the files of the app [name] and its logo agree. Call it in a test file of the app.
/// The size of [logo] is [DrawnLogo.size].
void testAppLogo({
  required Color color,
  required EdgeInsets devInsets,
  required bool isDevApp,
  required Widget Function({required bool dev}) logo,
  required String name,
}) {
  test(
    'a build with no flavor is the dev app, beside the official one',
    () {
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('\n  default-flavor: dev\n'),
      );
      // A phone with the two apps needs two ids: the name of the app is not enough.
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      final dev = _flavorIn(gradle: gradle, name: 'dev');
      expect(
        dev,
        contains('applicationIdSuffix = ".dev"'),
      );
      expect(dev, contains('"$name Dev"'));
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
      final official = await DrawnLogo.draw(
        tester,
        dev: false,
        logo: logo(dev: false),
      );
      expect(official.at(4, 60), isNot(_band));

      final dev = await DrawnLogo.draw(
        tester,
        dev: true,
        logo: logo(dev: true),
      );
      expect(dev.at(4, 60), _band);
      // The letters are holes: the E shows the background.
      expect(dev.at(34, 54), isNot(_band));
      expect(dev.rows, isNotEmpty);
      expect(dev.rows.last, lessThan(47));
      expect(
        dev.rows.last - dev.rows.first,
        closeTo((official.rows.last - official.rows.first) * 0.62, 2),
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
        return int.parse(RegExp('android:inset$side="([0-9]+)%"').firstMatch(xml)?[1] ?? fail('No inset for $side')) /
            100;
      }

      expect(
        devInsets,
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
        (color.r, middle.r),
        (color.g, middle.g),
        (color.b, middle.b),
      ]) {
        expect(
          got,
          moreOrLessEquals(want, epsilon: 16 / 255),
        );
      }
    },
  );
}

/// The block of the flavor [name], also with the name on its own line.
String? _flavorIn({
  required String gradle,
  required String name,
}) {
  return RegExp('create\\(\\s*"$name",?\\s*\\) \\{([^}]*)\\}').firstMatch(gradle)?[1];
}
