/// An empty folder on the disk, for one test.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Makes the folder. The end of the test deletes it, with its files.
/// What uses the folder closes first: register it after, with `addTearDown`, not with `tearDown`.
Directory tempFolder() {
  final folder = Directory.systemTemp.createTempSync('test_');
  addTearDown(() => folder.deleteSync(recursive: true));
  return folder;
}
