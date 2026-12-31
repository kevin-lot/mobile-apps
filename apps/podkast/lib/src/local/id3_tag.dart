/// The ID3v2 tag of an MP3 file: its frames, and their text.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

extension type const Id3Frame._(({Uint8List data, Id3FrameId id}) _value) {
  const Id3Frame({
    required Uint8List data,
    required Id3FrameId id,
  }) : this._((data: data, id: id));

  Uint8List get data {
    return _value.data;
  }

  Id3FrameId get id {
    return _value.id;
  }
}

/// What a frame has. No check: a file can have any frame, and the unknown ones
/// are left out.
extension type const Id3FrameId(String value) implements Object {
  static const chapter = Id3FrameId('CHAP');

  static const chapterTable = Id3FrameId('CTOC');

  /// `DDMM`, only in version 2.3.
  static const dayAndMonth = Id3FrameId('TDAT');

  static const recordingDate = Id3FrameId('TDRC');

  static const releaseDate = Id3FrameId('TDRL');

  static const title = Id3FrameId('TIT2');

  /// Only in version 2.3.
  static const year = Id3FrameId('TYER');
}

/// The [frames] of an ID3v2 tag, and its [version]: 3 or 4.
extension type const Id3Tag._(({List<Id3Frame> frames, int version}) _value) {
  const Id3Tag({
    required List<Id3Frame> frames,
    required int version,
  }) : this._((frames: frames, version: version));

  List<Id3Frame> get frames {
    return _value.frames;
  }

  int get version {
    return _value.version;
  }
}

/// The largest tag read: a cover takes some MB, chapters with images more.
const _maxTagBytes = 64 * 1024 * 1024;

/// The frames from [start], with their data unsynchronised and without
/// their extra bytes. Compressed and encrypted frames are left out.
List<Id3Frame> id3Frames({
  required Uint8List body,
  required int start,
  required int version,
}) {
  final frames = <Id3Frame>[];
  var at = start;
  while (at + 10 <= body.length && body[at] != 0) {
    final id = Id3FrameId(latin1.decode(body.sublist(at, at + 4)));
    final size = _frameSize(at: at, body: body, version: version);
    final flags = body[at + 9];
    final dataStart = at + 10;
    at = dataStart + size;
    if (at > body.length) break;
    if (_skipped(formatFlags: flags, version: version)) continue;
    // Version 2.4: a group byte, then a data length, come first.
    final extra = version == 4
        ? (flags & 0x40 == 0 ? 0 : 1) + (flags & 0x01 == 0 ? 0 : 4)
        : (flags & 0x20 == 0 ? 0 : 1);
    if (extra > size) continue;
    var data = Uint8List.sublistView(body, dataStart + extra, at);
    if (version == 4 && flags & 0x02 != 0) data = _resync(data);
    frames.add(Id3Frame(data: data, id: id));
  }
  return frames;
}

/// A text frame: its encoding byte, then the text, up to the first null.
String? id3Text(Uint8List data) {
  if (data.isEmpty) return null;
  final bytes = data.sublist(1);
  final text = switch (data[0]) {
    0 => latin1.decode(bytes),
    1 => _utf16(bytes, bigEndian: false),
    2 => _utf16(bytes, bigEndian: true),
    3 => utf8.decode(bytes, allowMalformed: true),
    _ => null,
  };
  return text?.split('\u0000').first;
}

/// Reads an ID3v2 tag, header included. Null when it is not such a tag.
Id3Tag? parseId3Tag(Uint8List tag) {
  final size = _tagSize(tag);
  if (size == null || tag.length < 10 + size) return null;
  final version = tag[3];
  final flags = tag[5];
  var body = Uint8List.sublistView(tag, 10, 10 + size);
  // Version 2.3 makes the whole tag "unsynchronised"; 2.4 each frame.
  if (version == 3 && flags & 0x80 != 0) body = _resync(body);
  final start = flags & 0x40 == 0 ? 0 : _extendedHeaderSize(body, version);
  if (start == null) return null;
  return Id3Tag(
    frames: id3Frames(
      body: body,
      start: start,
      version: version,
    ),
    version: version,
  );
}

/// The ID3v2 tag at the start of [file], header included, in one buffer.
Uint8List? readId3Tag(File file) {
  final RandomAccessFile raf;
  try {
    raf = file.openSync();
  } on FileSystemException {
    return null;
  }
  try {
    final header = raf.readSync(10);
    final size = _tagSize(header);
    if (size == null) return null;
    final tag = Uint8List(10 + size)..setRange(0, 10, header);
    return raf.readIntoSync(tag, 10) == size ? tag : null;
  } on FileSystemException {
    return null;
  } finally {
    raf.closeSync();
  }
}

/// The size of the extended header (v2.3: without its size field).
int? _extendedHeaderSize(
  Uint8List body,
  int version,
) {
  if (body.length < 4) return null;
  if (version == 4) return _syncsafe(body, 0);
  return 4 + ByteData.sublistView(body).getUint32(0);
}

/// The size of the frame at [at]. Some writers put a plain size in a
/// version 2.4 tag: it wins when only it ends on a frame boundary.
int _frameSize({
  required int at,
  required Uint8List body,
  required int version,
}) {
  final plain = ByteData.sublistView(body).getUint32(at + 4);
  if (version != 4) return plain;
  final syncsafe = _syncsafe(body, at + 4);
  if (syncsafe == plain || _isBoundary(body, at + 10 + syncsafe)) {
    return syncsafe;
  }
  return _isBoundary(body, at + 10 + plain) ? plain : syncsafe;
}

/// Whether a frame can end at [at]: the end of the tag, the padding, or
/// the id of the next frame.
bool _isBoundary(
  Uint8List body,
  int at,
) {
  if (at == body.length) return true;
  if (at > body.length) return false;
  // Padding: zeros up to the end of the tag.
  if (body[at] == 0) return body.skip(at).every((byte) => byte == 0);
  if (at + 4 > body.length) return false;
  return body.sublist(at, at + 4).every((c) => c >= 0x30 && c <= 0x39 || c >= 0x41 && c <= 0x5A);
}

/// Undoes the unsynchronisation: `FF 00` was `FF`.
Uint8List _resync(Uint8List bytes) {
  final out = BytesBuilder(copy: false);
  for (var i = 0; i < bytes.length; i++) {
    out.addByte(bytes[i]);
    if (bytes[i] == 0xFF && i + 1 < bytes.length && bytes[i + 1] == 0) i++;
  }
  return out.takeBytes();
}

bool _skipped({
  required int formatFlags,
  required int version,
}) {
  return version == 4 ? formatFlags & 0x0C != 0 : formatFlags & 0xC0 != 0;
}

int _syncsafe(
  Uint8List bytes,
  int at,
) {
  return bytes[at] << 21 | bytes[at + 1] << 14 | bytes[at + 2] << 7 | bytes[at + 3];
}

/// The size of the tag after its header, for ID3v2.3 and v2.4 only.
int? _tagSize(Uint8List header) {
  if (header.length < 10) return null;
  if (latin1.decode(header.sublist(0, 3)) != 'ID3') return null;
  if (header[3] != 3 && header[3] != 4) return null;
  final size = _syncsafe(header, 6);
  return size > _maxTagBytes ? null : size;
}

/// UTF-16: a byte order mark first, or [bigEndian].
String _utf16(
  Uint8List bytes, {
  required bool bigEndian,
}) {
  final (big, start) = switch (bytes) {
    [0xFF, 0xFE, ...] => (false, 2),
    [0xFE, 0xFF, ...] => (true, 2),
    _ => (bigEndian, 0),
  };
  final units = [
    for (var i = start; i + 1 < bytes.length; i += 2) big ? bytes[i] << 8 | bytes[i + 1] : bytes[i + 1] << 8 | bytes[i],
  ];
  return String.fromCharCodes(units);
}
