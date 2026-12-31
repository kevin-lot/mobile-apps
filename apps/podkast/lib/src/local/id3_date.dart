/// The date of an MP3 file: `audio_metadata_reader` keeps only its year.
library;

import 'dart:io';
import 'dart:typed_data';

import 'id3_tag.dart';

/// `2026-11-25T18:30:00`, `20261125`, `2026-11` or `2026`.
final _date = RegExp(
  r'^(?<y>\d{4})(?:[-/.]?(?<m>\d{2})(?:[-/.]?(?<d>\d{2})'
  r'(?:[T ](?<h>\d{2}):(?<min>\d{2})(?::(?<s>\d{2}))?)?)?)?',
);

/// The date in the ID3 tag of [file], or null.
DateTime? id3Date(File file) {
  return switch (readId3Tag(file)) {
    final tag? => parseId3Date(tag),
    null => null,
  };
}

/// Whether [date] can be a year alone: 1 January.
bool isYearOnly(DateTime date) {
  return date.month == 1 && date.day == 1;
}

/// The date of an ID3v2 tag: the release (`TDRL`), then the recording (`TDRC`,
/// or `TYER` and `TDAT`). A full date comes before a year alone.
DateTime? parseId3Date(Uint8List tag) {
  final parsed = parseId3Tag(tag);
  if (parsed == null) return null;
  final texts = <Id3FrameId, String>{
    for (final Id3Frame(:data, :id) in parsed.frames)
      if (const {
        Id3FrameId.dayAndMonth,
        Id3FrameId.recordingDate,
        Id3FrameId.releaseDate,
        Id3FrameId.year,
      }.contains(id))
        id: ?id3Text(data)?.trim(),
  };
  final dates = [
    for (final text in [
      texts[Id3FrameId.releaseDate],
      texts[Id3FrameId.recordingDate],
      _yearAndDay(
        day: texts[Id3FrameId.dayAndMonth],
        year: texts[Id3FrameId.year],
      ),
      texts[Id3FrameId.year],
    ])
      ?parseTagDate(text),
  ];
  return dates.where((date) => !isYearOnly(date)).firstOrNull ?? dates.firstOrNull;
}

/// The date that [text] starts with, or null. A missing month or day is 1.
DateTime? parseTagDate(String? text) {
  final match = text == null ? null : _date.firstMatch(text);
  if (match == null) return null;
  int part(
    String name,
    int missing,
  ) {
    return int.parse(match.namedGroup(name) ?? '$missing');
  }

  final date = DateTime(
    part('y', 0),
    part('m', 1),
    part('d', 1),
    part('h', 0),
    part('min', 0),
    part('s', 0),
  );
  // Not a date: the year 0, or a month 13 that moved to the next year.
  final isReal = date.year > 0 && date.month == part('m', 1) && date.day == part('d', 1);
  return isReal ? date : null;
}

/// ID3v2.3 has the year in `TYER`, and the day and the month in `TDAT`: `DDMM`.
String? _yearAndDay({
  required String? day,
  required String? year,
}) {
  return year?.length == 4 && day != null && day.length == 4
      ? '$year-${day.substring(2)}-${day.substring(0, 2)}'
      : null;
}
