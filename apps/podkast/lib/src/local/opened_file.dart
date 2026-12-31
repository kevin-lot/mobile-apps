/// A file that Android opened for the app: see [OpenedFile].
library;

import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

/// The number that Android gives to an open file.
extension type const FileDescriptor._(int value) implements Object {
  factory FileDescriptor(int value) {
    return tryParse(value) ?? (throw ArgumentError.value(value, 'value', 'must not be negative'));
  }

  static FileDescriptor? tryParse(int value) {
    return value < 0 ? null : FileDescriptor._(value);
  }
}

/// A file that has no path for `dart:io`, only an open [descriptor]. The tag
/// readers use [openSync] alone: the rest is not supported.
class OpenedFile implements File {
  const OpenedFile(
    this.path, {
    required this.descriptor,
  });

  final FileDescriptor descriptor;

  @override
  final String path;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnsupportedError('OpenedFile: ${invocation.memberName}');
  }

  /// Each reader has its own position. Closing one leaves the file open.
  @override
  RandomAccessFile openSync({FileMode mode = FileMode.read}) {
    return _Reader(this);
  }
}

class _Reader implements RandomAccessFile {
  _Reader(this._file) : _length = _seek(_file.descriptor.value, 0, _seekEnd);

  static const _seekEnd = 2;

  int _position = 0;

  final OpenedFile _file;
  final int _length;

  @override
  String get path {
    return _file.path;
  }

  @override
  void closeSync() {}

  @override
  int lengthSync() {
    return _length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnsupportedError('OpenedFile reader: ${invocation.memberName}');
  }

  @override
  int positionSync() {
    return _position;
  }

  @override
  int readByteSync() {
    return readSync(1).firstOrNull ?? -1;
  }

  @override
  int readIntoSync(
    List<int> buffer, [
    int start = 0,
    int? end,
  ]) {
    final bytes = readSync((end ?? buffer.length) - start);
    buffer.setRange(start, start + bytes.length, bytes);
    return bytes.length;
  }

  @override
  Uint8List readSync(int count) {
    // A broken tag can ask for more than the file has.
    final left = (_length - _position).clamp(0, count);
    final bytes = Uint8List(left);
    var done = 0;
    while (done < left) {
      final rest = Uint8List.sublistView(bytes, done);
      final read = _read(
        _file.descriptor.value,
        rest.address,
        rest.length,
        _position + done,
      );
      if (read < 0) {
        // RandomAccessFile asks for this exception.
        // ignore: hardening/throw_only_error
        throw FileSystemException('Not read', path);
      }
      if (read == 0) break;
      done += read;
    }
    _position += done;
    return Uint8List.sublistView(bytes, 0, done);
  }

  @override
  void setPositionSync(int position) {
    _position = position;
  }
}

/// Closes the [files] of `FolderAccess.open`.
void closeOpened(Iterable<File?> files) {
  for (final file in files) {
    if (file is OpenedFile) _close(file.descriptor.value);
  }
}

@Native<Int Function(Int)>(isLeaf: true, symbol: 'close')
external int _close(int descriptor);

@Native<IntPtr Function(Int, Pointer<Uint8>, Size, Int64)>(
  isLeaf: true,
  symbol: 'pread64',
)
external int _read(
  int descriptor,
  Pointer<Uint8> to,
  int count,
  int from,
);

@Native<Int64 Function(Int, Int64, Int)>(isLeaf: true, symbol: 'lseek64')
external int _seek(
  int descriptor,
  int offset,
  int from,
);
