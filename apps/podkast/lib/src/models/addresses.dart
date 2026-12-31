/// The addresses that identify a podcast and its files.
library;

import 'paths.dart';

/// The address of an image.
extension type const ArtworkUrl._(Uri value) implements Object {
  ArtworkUrl(Uri value) : this._(_checked(value, _allowed));

  static const _allowed = {..._app, ..._picked, ..._web};

  /// In the podcasts folder, closed to the other apps.
  bool get isInFolder {
    return _picked.contains(value.scheme);
  }

  /// A file of the app, or one of the podcasts folder: no server has it.
  bool get isOnDevice {
    return !_web.contains(value.scheme);
  }

  static ArtworkUrl? tryParse(String? text) {
    return switch (_parsed(text, _allowed)) {
      final value? => ArtworkUrl._(value),
      null => null,
    };
  }
}

/// The address of the audio of an episode.
extension type const AudioUrl._(Uri value) implements Object {
  AudioUrl(Uri value) : this._(_checked(value, _allowed));

  AudioUrl.ofFile(FilePath file) : this(Uri.file(file.value));

  static const _allowed = {..._app, ..._picked, ..._web};

  /// Null for an address that is not one of a file.
  FilePath? get file {
    return isFile ? FilePath.tryParse(value.toFilePath()) : null;
  }

  bool get isFile {
    return _app.contains(value.scheme);
  }

  /// A file of the app, or one of the podcasts folder: no server has it.
  bool get isOnDevice {
    return !_web.contains(value.scheme);
  }

  static AudioUrl? tryParse(String? text) {
    return switch (_parsed(text, _allowed)) {
      final value? => AudioUrl._(value),
      null => null,
    };
  }
}

/// The address of a Podcasting 2.0 chapters file.
extension type const ChaptersUrl._(Uri value) implements Object {
  ChaptersUrl(Uri value) : this._(_checked(value, _web));

  static ChaptersUrl? tryParse(String? text) {
    return switch (_parsed(text, _web)) {
      final value? => ChaptersUrl._(value),
      null => null,
    };
  }
}

/// The address of the feed of a podcast. The one of a show of the device is
/// its folder.
extension type const FeedUrl._(Uri value) implements Object {
  FeedUrl(Uri value) : this._(_checked(value, _allowed));

  static const _allowed = {..._app, ..._web};

  /// The folder of a show of the device. Null for an online feed.
  FolderUrl? get folder {
    return isFolder ? FolderUrl.tryParse('${Uri.directory(value.toFilePath())}') : null;
  }

  bool get isFolder {
    return _app.contains(value.scheme);
  }

  /// Equal for two addresses of one feed, whatever the scheme, the case of the
  /// host or the slash at the end.
  String get sameFeedKey {
    final path = value.path.endsWith('/') ? value.path.substring(0, value.path.length - 1) : value.path;
    final query = value.hasQuery ? '?${value.query}' : '';
    return '${value.host.toLowerCase()}$path$query';
  }

  static FeedUrl? tryParse(String? text) {
    return switch (_parsed(text, _allowed)) {
      final value? => FeedUrl._(value),
      null => null,
    };
  }
}

/// The address of a folder of the device. It ends with a `/`.
extension type const FolderUrl._(Uri value) implements Object {
  FolderUrl(Uri value) : this._(_checkedFolder(value));

  FolderUrl.ofRoot(RootFolder root) : this(Uri.directory(root.value));

  FolderUrl.ofShow(ShowFolder show) : this(Uri.directory(show.value));

  /// The address of the show in this folder.
  FeedUrl get feed {
    return FeedUrl(value);
  }

  ShowFolder get show {
    return ShowFolder(value.toFilePath());
  }

  static FolderUrl? tryParse(String? text) {
    return switch (_parsed(text, _app)) {
      final value? when _isFolder(value) => FolderUrl._(value),
      _ => null,
    };
  }

  /// Whether [url] is this folder, or is in it.
  bool holds(Uri url) {
    return '$url'.startsWith('$value');
  }
}

/// The name of a server, in lower case and without `www.`.
extension type const HostName._(String value) implements Object {
  factory HostName(String value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must not be empty'));
  }

  static final _www = RegExp(r'^www\.');

  static HostName? tryParse(String value) {
    return switch (value.toLowerCase().replaceFirst(_www, '')) {
      '' => null,
      final name => HostName._(name),
    };
  }
}

const _app = {'file'};

/// A file of the folder that the user picked: only the app can open it.
const _picked = {'content'};

const _web = {'http', 'https'};

Uri _checked(
  Uri value,
  Set<String> schemes,
) {
  if (_isOf(value, schemes)) return value;
  throw ArgumentError.value(
    '$value',
    'value',
    'must be one of $schemes',
  );
}

Uri _checkedFolder(Uri value) {
  if (_isFolder(_checked(value, _app))) return value;
  throw ArgumentError.value('$value', 'value', 'must be a folder');
}

/// The root of the phone is no folder of podcasts.
bool _isFolder(Uri value) {
  return value.path.endsWith('/') && ShowFolder.tryParse(value.toFilePath()) != null;
}

/// A file is one of this phone: its address has no host.
bool _isOf(
  Uri value,
  Set<String> schemes,
) {
  return schemes.contains(value.scheme) && (!_app.contains(value.scheme) || value.host.isEmpty);
}

Uri? _parsed(
  String? text,
  Set<String> schemes,
) {
  return switch (Uri.tryParse(text ?? '')) {
    final value? when _isOf(value, schemes) => value,
    _ => null,
  };
}
