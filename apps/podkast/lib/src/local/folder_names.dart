/// The names that the app gives in the podcasts folder: see [episodeFileName]
/// and [podcastFolderName]. design/podkast/feature/downloads-in-folder.md.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../models/episode.dart';
import 'local_scanner.dart' show audioMimeTypes;

/// The file of a folder that names its feed.
const linkFileName = '.podkast.json';

/// File systems limit a name to 255 bytes.
const _maxNameBytes = 255;

/// `2026-11-25 - Title.mp3`; without a date, `Title.mp3`.
String episodeFileName(Episode episode) {
  final date = switch (episode.publishedAt?.toLocal()) {
    final d? =>
      '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')} - ',
    null => '',
  };
  final extension = _audioExtension(episode);
  final room = _maxNameBytes - date.length - extension.length;
  return '$date${safeFileName(episode.title, maxBytes: room)}$extension';
}

/// The extension of [path] in lower case, with its dot; empty without.
String extensionOf(String path) {
  final name = path.split('/').last;
  final dot = name.lastIndexOf('.');
  return dot <= 0 ? '' : name.substring(dot).toLowerCase();
}

/// A hidden file of a copy that a killed copy can leave: see [partName].
bool isPartName(String name) => name.startsWith('.') && name.contains('.part.');

/// The feed that a [linkFileName] names. Null when it names none: the folder is
/// a show of its own.
Uri? linkedFeed(Uint8List link) {
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(link));
  } on FormatException {
    return null;
  }
  final feed = switch (json) {
    {'feedUrl': final String url} => Uri.tryParse(url),
    _ => null,
  };
  if (feed == null) return null;
  return feed.isScheme('http') || feed.isScheme('https') ? feed : null;
}

/// The hidden file of a copy to [path]: a short name, one for each [source].
/// The same extension, because Android adds one to a name of another type.
String partName(String source, String path) =>
    '.${sha1.convert(utf8.encode('$source\n$path')).toString().substring(0, 16)}'
    '.part${extensionOf(path)}';

/// The folder name of a podcast: its title, or `<title> (n)` from 2.
String podcastFolderName(String title, int n) {
  final name = safeFileName(title);
  return n < 2 ? name : '$name ($n)';
}

/// [name] without what file systems refuse (`/ \ : * ? " < > |`, control
/// characters, trailing dots), at most 100 characters and [maxBytes].
String safeFileName(String name, {int maxBytes = _maxNameBytes}) {
  var safe = name
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (safe.length > 100) {
    // Not after the first half of an emoji: it would stay broken.
    final end = _isHighSurrogate(safe.codeUnitAt(99)) ? 99 : 100;
    safe = safe.substring(0, end).trim();
  }
  // File systems count bytes: a CJK character takes 3.
  safe = _cutToBytes(safe, maxBytes);
  safe = safe.replaceFirst(RegExp(r'[. ]+$'), '');
  return safe.isEmpty ? 'Untitled' : safe;
}

String _audioExtension(Episode episode) {
  final fromUrl = extensionOf(episode.audioUrl.path);
  if (audioMimeTypes.containsKey(fromUrl)) return fromUrl;
  for (final MapEntry(:key, :value) in audioMimeTypes.entries) {
    if (value == episode.mimeType) return key;
  }
  return '.mp3';
}

/// [text] without its last characters, to at most [maxBytes] in UTF-8.
String _cutToBytes(String text, int maxBytes) {
  var cut = text;
  while (utf8.encode(cut).length > maxBytes) {
    cut = String.fromCharCodes(cut.runes.toList()..removeLast()).trim();
  }
  return cut;
}

bool _isHighSurrogate(int codeUnit) => codeUnit >= 0xD800 && codeUnit <= 0xDBFF;
