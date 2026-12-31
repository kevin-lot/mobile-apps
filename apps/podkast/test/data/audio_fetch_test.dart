import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/data/audio_fetch.dart';
import 'package:podkast/src/data/source_failure.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:shared_result/result.dart';

void main() {
  late Directory temp;
  setUp(() => temp = Directory.systemTemp.createTempSync('audio_fetch_test'));
  tearDown(() => temp.deleteSync(recursive: true));

  AudioFetch fetchOf(
    PodcastEpisode item,
    http.Client client,
  ) {
    return AudioFetch(item, client: client, directory: temp);
  }

  test(
    'the name keeps the audio extension, and is mp3 with none',
    () {
      String nameOf(String url) {
        return AudioFetch.nameOf(_item(url)).value;
      }

      expect(
        nameOf('https://example.com/a.M4A?token=x'),
        endsWith('.m4a'),
      );
      expect(
        nameOf('https://example.com/play/12'),
        endsWith('.mp3'),
      );
      expect(
        nameOf('https://example.com'),
        endsWith('.mp3'),
      );
    },
  );

  test(
    'it writes the audio, and tells the bytes and the size',
    () async {
      final told = <String>[];
      final fetch = fetchOf(
        _item('https://example.com/a.mp3'),
        MockClient.streaming(
          (_, _) async => http.StreamedResponse(
            Stream.fromIterable([
              [1, 2],
              [3],
            ]),
            200,
            contentLength: 3,
          ),
        ),
      );

      final result = await fetch.run(
        onBytes: (received, total) => told.add('${received.value}/${total?.value}'),
      );

      expect(result, isA<Ok<void, SourceFailure>>());
      expect(told, ['2/3', '3/3']);
      expect(fetch.part.readAsBytesSync(), [1, 2, 3]);
    },
  );

  test(
    'two fetches of one episode have two files',
    () {
      final item = _item('https://example.com/a.mp3');
      final client = MockClient((_) async => http.Response('', 200));
      expect(
        fetchOf(item, client).part.path,
        isNot(fetchOf(item, client).part.path),
      );
    },
  );

  test(
    'stopped before its start: no request',
    () async {
      var asked = 0;
      final fetch = fetchOf(
        _item('https://example.com/a.mp3'),
        MockClient((_) async {
          asked++;
          return http.Response('', 200);
        }),
      )..stop();

      expect(
        await fetch.run(),
        isA<Ok<void, SourceFailure>>(),
      );
      expect(asked, 0);
      expect(fetch.part.existsSync(), isFalse);
    },
  );
}

PodcastEpisode _item(String url) {
  return PodcastEpisode(
    Podcast(
      feedUrl: FeedUrl(
        Uri.parse(
          'https://example.com/feed.xml',
        ),
      ),
      title: 'Show',
    ),
    Episode(
      audioUrl: AudioUrl(Uri.parse(url)),
      guid: EpisodeId('a'),
      title: 'Episode',
    ),
  );
}
