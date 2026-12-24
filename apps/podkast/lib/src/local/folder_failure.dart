/// Why the app does not read or write the podcasts folder.
library;

import 'package:shared_result/result.dart';

sealed class FolderFailure implements Failure {
  const FolderFailure();

  @override
  String toString() => message;
}

/// Android does not do [operation], for another reason than [FolderMissing].
final class FolderCallFailed extends FolderFailure {
  const FolderCallFailed(this.operation, this.cause);

  final String? cause;
  final String operation;

  @override
  String get message => '$operation failed: $cause';
}

/// Nothing at [path] (an unmounted card, say), or the user took the access
/// back.
final class FolderMissing extends FolderFailure {
  const FolderMissing(this.path);

  final String path;

  @override
  String get message => 'Missing: $path';
}

/// Android gives no access to the folder that the user picked, for example on
/// an SD card. [reason] comes from the picker.
final class FolderNotPicked extends FolderFailure {
  const FolderNotPicked(this.reason);

  final String? reason;

  @override
  String get message => 'Not picked: $reason';
}

/// The `.podkast.json` of a new folder is not in the cache of the app.
final class LinkNotWritten extends FolderFailure {
  const LinkNotWritten(this.cause);

  final String cause;

  @override
  String get message => 'Link not written: $cause';
}

/// Too many folders have the [name] of a podcast.
final class NoFreeFolder extends FolderFailure {
  const NoFreeFolder(this.name);

  final String name;

  @override
  String get message => 'No free folder for $name';
}
