import 'dart:convert';

/// A part of an episode: from [start] to the start of the next chapter.
class Chapter {
  const Chapter({
    required this.start,
    required this.title,
  });

  final Duration start;
  final String title;

  @override
  int get hashCode {
    return Object.hash(start, title);
  }

  @override
  String toString() {
    return 'Chapter($start, $title)';
  }

  @override
  bool operator ==(Object other) {
    return other is Chapter && other.start == start && other.title == title;
  }
}

/// The chapter that plays at [position]: the last one to start at or before
/// it. Null before the first chapter, or without chapters.
Chapter? chapterAt(
  List<Chapter> chapters,
  Duration position,
) {
  Chapter? found;
  for (final chapter in chapters) {
    if (chapter.start > position) break;
    found = chapter;
  }
  return found;
}

/// The chapters of [encodeChapters]. Empty for null or a broken value.
List<Chapter> decodeChapters(String? json) {
  if (json == null) return const [];
  final Object? list;
  try {
    list = jsonDecode(json);
  } on FormatException {
    return const [];
  }
  if (list is! List) return const [];
  return sortedChapters([
    for (final item in list)
      if (item case {'start': final int ms, 'title': final String title})
        Chapter(
          start: Duration(milliseconds: ms),
          title: title,
        ),
  ]);
}

/// [chapters] as the database stores them: see [decodeChapters].
String encodeChapters(List<Chapter> chapters) {
  return jsonEncode([
    for (final chapter in chapters) {'start': chapter.start.inMilliseconds, 'title': chapter.title},
  ]);
}

/// Chapters in the order of their start. Drops the untitled ones and those
/// before 0. One start keeps its first chapter only.
List<Chapter> sortedChapters(Iterable<Chapter> raw) {
  final byStart = <Duration, Chapter>{};
  for (final Chapter(:start, :title) in raw) {
    final trimmed = title.trim();
    if (trimmed.isEmpty || start.isNegative) continue;
    byStart.putIfAbsent(
      start,
      () => Chapter(start: start, title: trimmed),
    );
  }
  return byStart.values.toList()..sort((a, b) => a.start.compareTo(b.start));
}
