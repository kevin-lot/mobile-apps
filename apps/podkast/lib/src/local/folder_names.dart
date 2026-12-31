/// The names that the app gives in the podcasts folder: see [episodeFileName]
/// and [podcastFolderName]. design/podkast/feature/downloads-in-folder.md.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../models/addresses.dart';
import '../models/episode.dart';
import '../models/paths.dart';
import 'local_scanner.dart' show audioMimeTypes;

/// The file of a folder that names its feed.
final linkFileName = FileName('.podkast.json');

/// `2026-11-25 - Title.mp3`; without a date, `Title.mp3`.
FileName episodeFileName(Episode episode) {
  final date = switch (episode.publishedAt?.toLocal()) {
    final d? =>
      '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')} - ',
    null => '',
  };
  final extension = _audioExtension(episode);
  final room = FileName.maxBytes - date.length - extension.length;
  final title = safeFileName(episode.title, maxBytes: room);
  return FileName('$date${title.value}$extension');
}

/// A hidden file of a copy that a killed copy can leave: see [partName].
bool isPartName(FileName name) {
  return name.isHidden && name.value.contains('.part.');
}

/// The feed that a [linkFileName] names. Null when it names none: the folder is
/// a show of its own.
FeedUrl? linkedFeed(Uint8List link) {
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(link));
  } on FormatException {
    return null;
  }
  final feed = switch (json) {
    {'feedUrl': final String url} => FeedUrl.tryParse(url),
    _ => null,
  };
  return feed == null || feed.isFolder ? null : feed;
}

/// The hidden file of a copy to [path]: a short name, one for each [source].
/// The same extension, because Android adds one to a name of another type.
FileName partName(
  File source,
  FilePath path,
) {
  final hash = sha1.convert(utf8.encode('${source.path}\n${path.value}'));
  return FileName('.${'$hash'.substring(0, 16)}.part${path.name.extension}');
}

/// The folder name of a podcast: its title, or `<title> (n)` from 2.
FileName podcastFolderName(
  String title,
  int n,
) {
  if (n < 2) return safeFileName(title);
  final suffix = ' ($n)';
  final name = safeFileName(
    title,
    maxBytes: FileName.maxBytes - suffix.length,
  );
  return FileName('${name.value}$suffix');
}

/// [name] without what file systems refuse (`/ \ : * ? " < > |`, control
/// characters, trailing dots), at most 100 characters and [maxBytes].
FileName safeFileName(
  String name, {
  int maxBytes = FileName.maxBytes,
}) {
  var safe = name.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (safe.length > 100) {
    // Not after the first half of an emoji: it would stay broken.
    final end = _isHighSurrogate(safe.codeUnitAt(99)) ? 99 : 100;
    safe = safe.substring(0, end).trim();
  }
  // File systems count bytes: a CJK character takes 3.
  safe = _cutToBytes(safe, maxBytes);
  safe = safe.replaceFirst(RegExp(r'[. ]+$'), '');
  return FileName(safe.isEmpty ? 'Untitled' : safe);
}

String _audioExtension(Episode episode) {
  final fromUrl = extensionOf(episode.audioUrl.value.path);
  if (audioMimeTypes.containsKey(fromUrl)) return fromUrl;
  for (final MapEntry(:key, :value) in audioMimeTypes.entries) {
    if (value == episode.mimeType) return key;
  }
  return '.mp3';
}

/// [text] without its last characters, to at most [maxBytes] in UTF-8.
String _cutToBytes(
  String text,
  int maxBytes,
) {
  var cut = text;
  while (utf8.encode(cut).length > maxBytes) {
    cut = String.fromCharCodes(cut.runes.toList()..removeLast()).trim();
  }
  return cut;
}

bool _isHighSurrogate(int codeUnit) {
  return codeUnit >= 0xD800 && codeUnit <= 0xDBFF;
}
