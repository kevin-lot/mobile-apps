/// The addresses that identify a podcast and its files.
library;

const _app = {'file'};

/// A file of the folder that the user picked: only the app can open it.
const _picked = {'content'};

const _web = {'http', 'https'};

/// The address of an image.
extension type const ArtworkUrl._(Uri value) implements Object {
  ArtworkUrl(Uri value) : this._(_checked(value, _allowed));

  static const _allowed = {..._app, ..._picked, ..._web};

  /// In the podcasts folder, closed to the other apps.
  bool get isInFolder => _picked.contains(value.scheme);

  /// A file of the app, or one of the podcasts folder: no server has it.
  bool get isOnDevice => !_web.contains(value.scheme);

  static ArtworkUrl? tryParse(String? text) =>
      switch (_parsed(text, _allowed)) {
        final value? => ArtworkUrl._(value),
        null => null,
      };
}

/// The address of the audio of an episode.
extension type const AudioUrl._(Uri value) implements Object {
  AudioUrl(Uri value) : this._(_checked(value, _allowed));

  static const _allowed = {..._app, ..._picked, ..._web};

  bool get isFile => _app.contains(value.scheme);

  /// A file of the app, or one of the podcasts folder: no server has it.
  bool get isOnDevice => !_web.contains(value.scheme);

  static AudioUrl? tryParse(String? text) => switch (_parsed(text, _allowed)) {
    final value? => AudioUrl._(value),
    null => null,
  };
}

/// The address of a Podcasting 2.0 chapters file.
extension type const ChaptersUrl._(Uri value) implements Object {
  ChaptersUrl(Uri value) : this._(_checked(value, _web));

  static ChaptersUrl? tryParse(String? text) => switch (_parsed(text, _web)) {
    final value? => ChaptersUrl._(value),
    null => null,
  };
}

/// The address of the feed of a podcast. The one of a show of the device is
/// its folder.
extension type const FeedUrl._(Uri value) implements Object {
  FeedUrl(Uri value) : this._(_checked(value, _allowed));

  static const _allowed = {..._app, ..._web};

  /// The folder of a show of the device. Null for an online feed.
  FolderUrl? get folder =>
      isFolder ? FolderUrl.ofPath(value.toFilePath()) : null;

  bool get isFolder => _app.contains(value.scheme);

  static FeedUrl? tryParse(String? text) => switch (_parsed(text, _allowed)) {
    final value? => FeedUrl._(value),
    null => null,
  };
}

/// The address of a folder of the device. It ends with a `/`.
extension type const FolderUrl._(Uri value) implements Object {
  FolderUrl(Uri value) : this._(_checkedFolder(value));

  FolderUrl.ofPath(String path) : this(Uri.directory(path));

  /// The address of the show in this folder.
  FeedUrl get feed => FeedUrl(value);

  /// Whether [url] is this folder, or is in it.
  bool holds(Uri url) => '$url'.startsWith('$value');

  static FolderUrl? tryParse(String? text) => switch (_parsed(text, _app)) {
    final value? when value.path.endsWith('/') => FolderUrl._(value),
    _ => null,
  };
}

Uri _checked(Uri value, Set<String> schemes) {
  if (schemes.contains(value.scheme)) return value;
  throw ArgumentError.value(value, 'value', 'must be one of $schemes');
}

Uri _checkedFolder(Uri value) {
  if (_checked(value, _app).path.endsWith('/')) return value;
  throw ArgumentError.value(value, 'value', 'must end with /');
}

Uri? _parsed(String? text, Set<String> schemes) =>
    switch (Uri.tryParse(text ?? '')) {
      final value? when schemes.contains(value.scheme) => value,
      _ => null,
    };
