import 'dart:convert';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/local/folder_names.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/paths.dart';

void main() {
  test(
    'file names: date, safe title, the audio extension',
    () {
      expect(
        episodeFileName(
          _episode(
            '1',
            date: DateTime(2026, 11, 5),
            title: ' What? / Why: ',
          ),
        ),
        '2026-11-05 - What Why.m4a',
      );
      expect(
        episodeFileName(
          Episode(
            audioUrl: AudioUrl(Uri.parse('https://x.com/play?id=2')),
            guid: EpisodeId('2'),
            mimeType: 'audio/mpeg',
            title: 'Trailer...',
          ),
        ),
        'Trailer.mp3',
      );
      expect(safeFileName('a' * 150), hasLength(100));
      // An emoji at the cut is left out, not cut in two.
      expect(safeFileName('${'a' * 99}😀b'), 'a' * 99);
    },
  );

  test(
    'a long name is cut to 255 bytes, with its date and extension',
    () {
      // 90 Japanese characters take 270 bytes.
      expect(safeFileName('話' * 90), '話' * 85);
      final name = episodeFileName(
        _episode(
          '1',
          date: DateTime(2026, 11, 5),
          title: '話' * 90,
        ),
      );
      expect(name, '2026-11-05 - ${'話' * 79}.m4a');
      expect(
        utf8.encode(name.value).length,
        lessThanOrEqualTo(255),
      );
    },
  );

  test(
    'a name that fits keeps all its characters',
    () {
      final title = '話' * 79;
      expect(safeFileName(title), title);
    },
  );

  test(
    'the folder of a podcast: its title, then (2)',
    () {
      expect(
        podcastFolderName('Les pieds: sur terre', 1),
        'Les pieds sur terre',
      );
      expect(
        podcastFolderName('Les pieds: sur terre', 2),
        'Les pieds sur terre (2)',
      );
    },
  );

  test(
    'the number of a folder with a long name fits in the 255 bytes',
    () {
      expect(podcastFolderName('話' * 90, 1), '話' * 85);
      expect(
        podcastFolderName('話' * 90, 2),
        '${'話' * 83} (2)',
      );
    },
  );

  test(
    'a part file is hidden, and keeps the extension',
    () {
      final part = partName(
        File('/cache/a.part'),
        FilePath('/music/P/2026 - A.mp3'),
      );
      expect(part, startsWith('.'));
      expect(part, endsWith('.part.mp3'));
      expect(isPartName(part), isTrue);
      expect(
        isPartName(FileName('2026 - A.mp3')),
        isFalse,
      );
    },
  );
}

Episode _episode(
  String idText, {
  DateTime? date,
  String? title,
}) {
  return Episode(
    audioUrl: AudioUrl(Uri.parse('https://rf.net/$idText.m4a')),
    guid: EpisodeId(idText),
    publishedAt: date,
    title: title ?? 'Episode $idText',
  );
}
