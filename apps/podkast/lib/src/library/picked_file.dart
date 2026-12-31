/// The files that the user picks: see [pickText].
library;

import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:shared_result/result.dart';

/// The app does not read the file that the user picked. [cause] comes from the
/// system.
final class PickedFileNotRead implements Failure {
  const PickedFileNotRead(this.cause);

  final String cause;

  @override
  String get message {
    return 'Not read: $cause';
  }

  @override
  String toString() {
    return message;
  }
}

/// The text of the file that the user picks; null when cancelled.
Future<Result<String?, PickedFileNotRead>> pickText() async {
  try {
    final file = await openFile();
    return Ok(await file?.readAsString());
  } on FileSystemException catch (e) {
    return Err(PickedFileNotRead('$e'));
  } on FormatException catch (e) {
    return Err(PickedFileNotRead(e.message));
  } on PlatformException catch (e) {
    return Err(PickedFileNotRead('$e'));
  }
}
