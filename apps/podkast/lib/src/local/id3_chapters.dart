/// The chapters of an MP3 file: ID3v2 `CHAP` and `CTOC` frames.
/// `audio_metadata_reader` reads only the chapters of MP4 files.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:shared_result/result.dart';

import '../models/addresses.dart';
import '../models/chapter.dart';
import 'folder_access.dart';
import 'folder_failure.dart';
import 'id3_tag.dart';
import 'opened_file.dart';

/// A [chapter], with the [element] that names it in the tables.
extension type const _ListedChapter._(
  ({Chapter chapter, String element}) _value,
) {
  const _ListedChapter({
    required Chapter chapter,
    required String element,
  }) : this._((chapter: chapter, element: element));

  Chapter get chapter {
    return _value.chapter;
  }

  String get element {
    return _value.element;
  }
}

/// A table of contents: a `CTOC` frame.
class _Toc {
  const _Toc({
    required this.element,
    required this.entries,
    required this.topLevel,
  });

  final String element;
  final List<String> entries;
  final bool topLevel;
}

/// The chapters of the file at [audio]: of the app, or of the podcasts folder.
Future<Result<List<Chapter>, FolderFailure>> deviceChapters(
  AudioUrl audio, {
  required FolderAccess folder,
}) async {
  if (audio.isFile) return Ok(await id3Chapters(File.fromUri(audio.value)));
  switch (await folder.open([audio])) {
    case Err(:final failure):
      return Err(failure);
    case Ok(value: final opened):
      try {
        return Ok(switch (opened.single) {
          final file? => await id3Chapters(file),
          null => const [],
        });
      } finally {
        closeOpened(opened);
      }
  }
}

/// The chapters of [file]. Empty when it has no ID3v2.3 or v2.4 tag, or
/// no chapters, or cannot be read.
Future<List<Chapter>> id3Chapters(File file) {
  // A tag with a cover has some MB: read and parse it off the UI isolate.
  return Isolate.run(
    () => switch (readId3Tag(file)) {
      final tag? => parseId3Chapters(tag),
      null => const <Chapter>[],
    },
  );
}

/// The chapters of an ID3v2 tag, header included. When a top-level `CTOC`
/// exists, only the chapters it lists, also through nested `CTOC` frames.
List<Chapter> parseId3Chapters(Uint8List tag) {
  final parsed = parseId3Tag(tag);
  if (parsed == null) return const [];
  final Id3Tag(:frames, :version) = parsed;
  final chapters = <String, Chapter>{};
  final tocs = <String, _Toc>{};
  for (final Id3Frame(:data, :id) in frames) {
    switch (id) {
      case Id3FrameId.chapter:
        if (_chapter(data, version) case _ListedChapter(
          :final chapter,
          :final element,
        )) {
          chapters[element] = chapter;
        }
      case Id3FrameId.chapterTable:
        if (_toc(data) case final toc?) tocs[toc.element] = toc;
    }
  }
  final top = tocs.values.where((toc) => toc.topLevel).firstOrNull;
  if (top == null) return sortedChapters(chapters.values);
  return sortedChapters([
    for (final element in _listed(top, tocs, {})) ?chapters[element],
  ]);
}

/// The `CHAP` frame: its element id, its start, and the title of its
/// `TIT2` sub-frame.
_ListedChapter? _chapter(
  Uint8List data,
  int version,
) {
  final end = data.indexOf(0);
  if (end < 0 || end + 17 > data.length) return null;
  final element = latin1.decode(data.sublist(0, end));
  final startMs = ByteData.sublistView(data, end + 1).getUint32(0);
  final title = [
    for (final sub in id3Frames(
      body: data,
      start: end + 17,
      version: version,
    ))
      if (sub.id == Id3FrameId.title) id3Text(sub.data),
  ].firstOrNull;
  if (title == null) return null;
  return _ListedChapter(
    chapter: Chapter(
      start: Duration(milliseconds: startMs),
      title: title,
    ),
    element: element,
  );
}

/// The chapter elements that [toc] lists, in order, through nested tables.
/// [seen] stops a loop of tables.
List<String> _listed(
  _Toc toc,
  Map<String, _Toc> tocs,
  Set<String> seen,
) {
  if (!seen.add(toc.element)) return const [];
  return [
    for (final entry in toc.entries)
      ...switch (tocs[entry]) {
        final nested? => _listed(nested, tocs, seen),
        null => [entry],
      },
  ];
}

/// The `CTOC` frame: its element id, whether it is the top level, and its
/// entries: element ids.
_Toc? _toc(Uint8List data) {
  final end = data.indexOf(0);
  if (end < 0 || end + 3 > data.length) return null;
  final entries = <String>[];
  var at = end + 3;
  for (var i = 0; i < data[end + 2]; i++) {
    final childEnd = data.indexOf(0, at);
    if (childEnd < 0) return null;
    entries.add(latin1.decode(data.sublist(at, childEnd)));
    at = childEnd + 1;
  }
  return _Toc(
    element: latin1.decode(data.sublist(0, end)),
    entries: entries,
    topLevel: data[end + 1] & 0x02 != 0,
  );
}
