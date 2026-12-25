/// The bytes of an image that a test draws.
library;

import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

extension ImageBytes on Image {
  Future<ByteData> readBytes({
    ImageByteFormat format = ImageByteFormat.rawRgba,
  }) async =>
      await toByteData(format: format) ?? fail('The engine gave no bytes');
}
