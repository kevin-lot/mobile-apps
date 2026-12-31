import 'dart:io';
import 'dart:typed_data';

/// A frame [header], and where it starts.
extension type const _FoundFrame._(({_FrameHeader header, int offset}) _value) {
  const _FoundFrame({
    required _FrameHeader header,
    required int offset,
  }) : this._((header: header, offset: offset));

  _FrameHeader get header {
    return _value.header;
  }

  int get offset {
    return _value.offset;
  }
}

/// Bitrates in kbit/s, indexed by the 4-bit header field (0 = free, 15 = bad).
const _bitratesV1 = {
  1: [0, 32, 64, 96, 128, 160, 192, 224, 256, 288, 320, 352, 384, 416, 448],
  2: [0, 32, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 384],
  3: [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320],
};

const _bitratesV2 = {
  1: [0, 32, 48, 56, 64, 80, 96, 112, 128, 144, 160, 176, 192, 224, 256],
  2: [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160],
  3: [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160],
};

const _sampleRates = {
  _Version.mpeg1: [44100, 48000, 32000],
  _Version.mpeg2: [22050, 24000, 16000],
  _Version.mpeg25: [11025, 12000, 8000],
};

/// How far past the tags to look for the first frame.
const _syncSearchWindow = 64 * 1024;

enum _Version { mpeg1, mpeg2, mpeg25 }

class _FrameHeader {
  const _FrameHeader({
    required this.bitrate,
    required this.layer,
    required this.mono,
    required this.padding,
    required this.sampleRate,
    required this.version,
  });

  /// In bit/s.
  final int bitrate;

  final int layer;
  final bool mono;
  final bool padding;
  final int sampleRate;
  final _Version version;

  int get frameLength {
    final pad = padding ? 1 : 0;
    if (layer == 1) return (12 * bitrate ~/ sampleRate + pad) * 4;
    final factor = layer == 3 && version != _Version.mpeg1 ? 72 : 144;
    return factor * bitrate ~/ sampleRate + pad;
  }

  int get samplesPerFrame {
    return switch (layer) {
      1 => 384,
      2 => 1152,
      _ => version == _Version.mpeg1 ? 1152 : 576,
    };
  }

  /// Layer III side information, between the header and the Xing tag.
  int get sideInfoSize {
    return switch ((version, mono)) {
      (_Version.mpeg1, true) => 17,
      (_Version.mpeg1, false) => 32,
      (_, true) => 9,
      (_, false) => 17,
    };
  }

  static _FrameHeader? parse(
    Uint8List b,
    int at,
  ) {
    if (at + 4 > b.length || b[at] != 0xFF || b[at + 1] & 0xE0 != 0xE0) {
      return null;
    }
    final version = switch ((b[at + 1] >> 3) & 0x3) {
      0 => _Version.mpeg25,
      2 => _Version.mpeg2,
      3 => _Version.mpeg1,
      _ => null, // reserved
    };
    final layer = switch ((b[at + 1] >> 1) & 0x3) {
      1 => 3,
      2 => 2,
      3 => 1,
      _ => null, // reserved
    };
    final bitrateIndex = b[at + 2] >> 4;
    final sampleRateIndex = (b[at + 2] >> 2) & 0x3;
    final bitrates = (version == _Version.mpeg1 ? _bitratesV1 : _bitratesV2)[layer];
    final sampleRates = _sampleRates[version];
    if (version == null ||
        layer == null ||
        bitrates == null ||
        sampleRates == null ||
        bitrateIndex == 0 ||
        bitrateIndex == 15 ||
        sampleRateIndex == 3) {
      return null;
    }
    return _FrameHeader(
      bitrate: bitrates[bitrateIndex] * 1000,
      layer: layer,
      mono: (b[at + 3] >> 6) == 3,
      padding: (b[at + 2] >> 1) & 0x1 == 1,
      sampleRate: sampleRates[sampleRateIndex],
      version: version,
    );
  }
}

/// The duration of an MP3 file, from its frame headers. The estimate of
/// `audio_metadata_reader` is wrong for some LAME files (design/podkast/feature/mp3-duration.md).
Duration? mp3Duration(File file) {
  final RandomAccessFile raf;
  try {
    raf = file.openSync();
  } on FileSystemException {
    return null;
  }
  try {
    return _duration(raf);
  } on FileSystemException {
    return null;
  } finally {
    raf.closeSync();
  }
}

Duration? _duration(RandomAccessFile raf) {
  final length = raf.lengthSync();
  final audioStart = _id3v2Size(raf);
  final audioEnd = length - (_hasId3v1(raf, length) ? 128 : 0);

  raf.setPositionSync(audioStart);
  final window = raf.readSync(_syncSearchWindow);
  final first = _findFrame(window, 0);
  if (first == null) return null;
  final _FoundFrame(:header, :offset) = first;

  // Xing/Info sits right after the side information; VBRI at a fixed 32.
  final tagOffset = offset + 4 + header.sideInfoSize;
  final vbriOffset = offset + 36;
  final frames = _xingFrameCount(window, tagOffset) ?? _vbriFrameCount(window, vbriOffset);
  if (frames != null && frames > 0) {
    // LAME stores the silence it added at both ends; drop it to match the
    // decoded length (what ffprobe and the players report).
    final samples = frames * header.samplesPerFrame - _lameGapSamples(window, tagOffset);
    return _microseconds(samples / header.sampleRate);
  }

  // No frame count: assume CBR. A tag frame without a count can have
  // another bitrate: measure from the next frame.
  var dataStart = audioStart + offset;
  var bitrate = header.bitrate;
  if (_hasTag(window, tagOffset) || _hasVbri(window, vbriOffset)) {
    final next = _findFrame(window, offset + header.frameLength);
    if (next == null) return null;
    dataStart = audioStart + next.offset;
    bitrate = next.header.bitrate;
  }
  final audioBytes = audioEnd - dataStart;
  if (audioBytes <= 0) return null;
  return _microseconds(audioBytes * 8 / bitrate);
}

/// The first frame header at or after [start]. A second header must follow it:
/// random bytes often look like a sync word.
_FoundFrame? _findFrame(
  Uint8List bytes,
  int start,
) {
  for (var i = start; i + 4 <= bytes.length; i++) {
    if (bytes[i] != 0xFF) continue;
    final header = _FrameHeader.parse(bytes, i);
    if (header == null) continue;
    final next = i + header.frameLength;
    if (next + 4 <= bytes.length && _FrameHeader.parse(bytes, next) == null) {
      continue;
    }
    return _FoundFrame(header: header, offset: i);
  }
  return null;
}

bool _hasId3v1(
  RandomAccessFile raf,
  int length,
) {
  if (length < 128) return false;
  raf.setPositionSync(length - 128);
  return _matches(raf.readSync(3), 0, 'TAG');
}

bool _hasTag(
  Uint8List b,
  int at,
) {
  return _matches(b, at, 'Xing') || _matches(b, at, 'Info');
}

bool _hasVbri(
  Uint8List b,
  int at,
) {
  return _matches(b, at, 'VBRI');
}

int _id3v2Size(RandomAccessFile raf) {
  raf.setPositionSync(0);
  final h = raf.readSync(10);
  if (h.length < 10 || !_matches(h, 0, 'ID3')) return 0;
  final size = (h[6] << 21) | (h[7] << 14) | (h[8] << 7) | h[9];
  final hasFooter = h[5] & 0x10 != 0;
  return 10 + size + (hasFooter ? 10 : 0);
}

/// Encoder delay and padding from the LAME extension of a Xing/Info header,
/// or 0. LAME and ffmpeg write it.
int _lameGapSamples(
  Uint8List b,
  int at,
) {
  final flags = _uint32(b, at + 4);
  // The extension follows the optional frames, bytes, TOC and quality fields.
  var lame = at + 8;
  if (flags & 0x1 != 0) lame += 4;
  if (flags & 0x2 != 0) lame += 4;
  if (flags & 0x4 != 0) lame += 100;
  if (flags & 0x8 != 0) lame += 4;
  if (lame + 24 > b.length) return 0;
  if (!['LAME', 'Lavc', 'Lavf'].any((tag) => _matches(b, lame, tag))) return 0;
  // 12-bit delay and 12-bit padding, 21 bytes into the extension.
  final d = lame + 21;
  final delay = (b[d] << 4) | (b[d + 1] >> 4);
  final padding = ((b[d + 1] & 0x0F) << 8) | b[d + 2];
  return delay + padding;
}

bool _matches(
  Uint8List b,
  int at,
  String tag,
) {
  if (at < 0 || at + tag.length > b.length) return false;
  for (var i = 0; i < tag.length; i++) {
    if (b[at + i] != tag.codeUnitAt(i)) return false;
  }
  return true;
}

Duration _microseconds(double seconds) {
  return Duration(microseconds: (seconds * Duration.microsecondsPerSecond).round());
}

int _uint32(
  Uint8List b,
  int at,
) {
  return (b[at] << 24) | (b[at + 1] << 16) | (b[at + 2] << 8) | b[at + 3];
}

int? _vbriFrameCount(
  Uint8List b,
  int at,
) {
  if (!_hasVbri(b, at) || at + 18 > b.length) return null;
  return _uint32(b, at + 14);
}

int? _xingFrameCount(
  Uint8List b,
  int at,
) {
  if (!_hasTag(b, at) || at + 12 > b.length) return null;
  final flags = _uint32(b, at + 4);
  return flags & 0x1 != 0 ? _uint32(b, at + 8) : null;
}
