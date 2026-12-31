/// The font of Android in a test: see [loadRoboto].
library;

import 'dart:io';

import 'package:flutter/services.dart';

/// The letters of the test font are much wider than those of the phone. A test
/// that measures a row needs the real ones, from the SDK of Flutter.
Future<void> loadRoboto() async {
  final sdk = Platform.environment['FLUTTER_ROOT'] ?? (throw StateError('flutter test sets FLUTTER_ROOT'));
  final fonts = '$sdk/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium']) {
    final bytes = File('$fonts/Roboto-$weight.ttf').readAsBytesSync();
    loader.addFont(
      Future.value(
        ByteData.sublistView(bytes),
      ),
    );
  }
  await loader.load();
}
