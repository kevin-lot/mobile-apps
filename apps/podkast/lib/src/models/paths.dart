/// The folders and the files of the phone, and their names.
library;

import 'dart:convert';

/// What makes two names the same for Android, which does not see the case.
extension type const FileKey._(String value) implements Object {}

/// The name of a file or of a folder: no `/`, and not more than [maxBytes].
extension type const FileName._(String value) implements Object {
  factory FileName(String value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must be a file name'));
  }

  /// The limit of the file systems.
  static const maxBytes = 255;

  String get extension {
    return extensionOf(value);
  }

  bool get isHidden {
    return value.startsWith('.');
  }

  FileKey get key {
    return FileKey._(value.toLowerCase());
  }

  String get withoutExtension {
    return value.substring(0, value.length - extension.length);
  }

  static FileName? tryParse(String value) {
    if (const {'', '.', '..'}.contains(value) || value.contains('/')) {
      return null;
    }
    return utf8.encode(value).length > maxBytes ? null : FileName._(value);
  }
}

/// The path of a file: it starts with `/`.
extension type const FilePath._(String value) implements Object {
  factory FilePath(String value) {
    return tryParse(value) ??
        (throw ArgumentError.value(
          value,
          'value',
          'must be the path of a file',
        ));
  }

  FileName get name {
    return _checkedName(value);
  }

  static FilePath? tryParse(String value) {
    return _nameOf(value) == null ? null : FilePath._(value);
  }
}

/// The podcasts folder, that the user picks. No `/` at the end.
extension type const RootFolder._(String value) implements Object {
  factory RootFolder(String value) {
    return tryParse(value) ??
        (throw ArgumentError.value(
          value,
          'value',
          'must be the path of a folder',
        ));
  }

  /// The show of the files that are directly in the root.
  ShowFolder get looseFiles {
    return ShowFolder._(value);
  }

  FileName get name {
    return _checkedName(value);
  }

  /// A `/` at the end of [value] goes.
  static RootFolder? tryParse(String? value) {
    return switch (_folder(value)) {
      final path? => RootFolder._(path),
      null => null,
    };
  }

  ShowFolder show(FileName name) {
    return ShowFolder._('$value/${name.value}');
  }

  /// The show that has [file]: the root only holds loose files, its subfolders
  /// are shows. Null for a file that is not in the root.
  ShowFolder? showOf(FilePath file) {
    if (!file.value.startsWith('$value/')) return null;
    final inside = file.value.substring(value.length + 1).split('/');
    if (inside.length == 1) return looseFiles;
    return ShowFolder.tryParse('$value/${inside.first}');
  }
}

/// The folder of a show, in the [RootFolder] or the root itself. No `/` at the
/// end.
extension type const ShowFolder._(String value) implements Object {
  factory ShowFolder(String value) {
    return tryParse(value) ??
        (throw ArgumentError.value(
          value,
          'value',
          'must be the path of a folder',
        ));
  }

  FileName get name {
    return _checkedName(value);
  }

  /// A `/` at the end of [value] goes.
  static ShowFolder? tryParse(String? value) {
    return switch (_folder(value)) {
      final path? => ShowFolder._(path),
      null => null,
    };
  }

  FilePath file(FileName name) {
    return FilePath._('$value/${name.value}');
  }

  /// Whether [file] is in this folder, and not in a folder of it.
  bool hasDirectly(FilePath file) {
    return file == this.file(file.name);
  }
}

/// The extension of [path] in lower case, with its dot; empty without.
String extensionOf(String path) {
  final name = path.split('/').last;
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot).toLowerCase();
}

/// The last part of [path], the value of a type of this file.
FileName _checkedName(String path) {
  return _nameOf(path) ?? (throw StateError('The type refuses this path: $path'));
}

String? _folder(String? value) {
  if (value == null) return null;
  final path = value.endsWith('/') ? value.substring(0, value.length - 1) : value;
  return _nameOf(path) == null ? null : path;
}

/// The last part of [path]. Null when it is not the path of a file or a folder.
FileName? _nameOf(String path) {
  return path.startsWith('/') ? FileName.tryParse(path.split('/').last) : null;
}
