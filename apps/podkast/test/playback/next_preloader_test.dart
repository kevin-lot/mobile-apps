import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';
import 'package:podkast/src/models/podcast.dart';
import 'package:podkast/src/models/podcast_episode.dart';
import 'package:podkast/src/playback/next_preloader.dart';

final _podcast = Podcast(
  feedUrl: FeedUrl(
    Uri.parse(
      'https://example.com/feed.xml',
    ),
  ),
  title: 'Show',
);

void main() {
  late Directory temp;
  late List<Uri> fetched;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('next_preloader_test');
    fetched = [];
  });
  tearDown(() => temp.deleteSync(recursive: true));

  /// Serves each path as its content; 404 for "missing".
  NextPreloader preloader({int status = 200}) {
    return NextPreloader(
      directory: Directory(temp.path),
      httpClient: MockClient((request) async {
        fetched.add(request.url);
        return http.Response(request.url.path, status);
      }),
    );
  }

  List<String> files() {
    return temp.listSync().map((f) => f.uri.pathSegments.last).toList()..sort();
  }

  test(
    'fetches the next episode into a file, once',
    () async {
      final next = preloader();
      expect(next.fileFor(_item('a')), isNull);

      next.prepare(_item('a'));
      expect(next.fetching, _item('a'));
      next.prepare(_item('a')); // Being fetched: not again.
      await next.pending;

      final url = next.fileFor(_item('a')) ?? fail('The file is fetched');
      final file = File.fromUri(url.value);
      expect(file.readAsStringSync(), '/a.MP3');
      expect(file.path, endsWith('.mp3'));
      next.prepare(_item('a')); // Fetched: not again.
      expect(next.fetching, isNull);
      expect(fetched, hasLength(1));
    },
  );

  test(
    'keeps only the episode in the player and the next one',
    () async {
      final next = preloader();
      next.prepare(_item('a'));
      await next.pending;
      next.prepare(_item('b'), keep: _item('a'));
      await next.pending;
      expect(files(), hasLength(2));

      // "a" ended: "b" plays, "c" is next.
      next.prepare(_item('c'), keep: _item('b'));
      await next.pending;

      expect(next.fileFor(_item('a')), isNull);
      expect(next.fileFor(_item('b')), isNotNull);
      expect(next.fileFor(_item('c')), isNotNull);
      expect(files(), hasLength(2));
    },
  );

  test(
    'a failed fetch leaves no file and is not tried again',
    () async {
      final next = preloader(status: 404);
      next.prepare(_item('a'));
      await next.pending;

      expect(next.fileFor(_item('a')), isNull);
      expect(files(), isEmpty);
      next.prepare(_item('a'));
      expect(next.fetching, isNull);
      expect(fetched, hasLength(1));
    },
  );

  test(
    'a server that sends more than it said: no file, not tried '
    'again',
    () async {
      final next = NextPreloader(
        directory: Directory(temp.path),
        httpClient: MockClient.streaming((request, _) async {
          fetched.add(request.url);
          return http.StreamedResponse(
            Stream.value([1, 2, 3]),
            200,
            contentLength: 2,
          );
        }),
      );
      next.prepare(_item('a'));
      await next.pending;

      expect(files(), isEmpty);
      next.prepare(_item('a'));
      expect(next.fetching, isNull);
      expect(fetched, hasLength(1));
    },
  );

  test(
    'the part file of a killed app goes',
    () async {
      File('${temp.path}/old.mp3.part').writeAsBytesSync([1]);
      final next = preloader();
      next.prepare(_item('a'));
      await next.pending;

      expect(files(), [endsWith('.mp3')]);
    },
  );

  test(
    'it names the app, and the file of an address with no extension is an '
    'mp3',
    () async {
      final agents = <String?>[];
      final next = NextPreloader(
        directory: Directory(temp.path),
        httpClient: MockClient((request) async {
          agents.add(request.headers['User-Agent']);
          return http.Response('audio', 200);
        }),
      );
      next.prepare(
        PodcastEpisode(
          _podcast,
          Episode(
            audioUrl: AudioUrl(
              Uri.parse(
                'https://cdn.example.com/play/12',
              ),
            ),
            guid: EpisodeId('12'),
            title: 'Episode 12',
          ),
        ),
      );
      await next.pending;

      expect(agents, [startsWith('Podkast/')]);
      expect(files(), [endsWith('.mp3')]);
    },
  );

  group(
    'a fetch no longer needed',
    () {
      /// The body of each episode, filled by the test chunk by chunk.
      late Map<String, StreamController<List<int>>> bodies;
      setUp(() => bodies = {});

      NextPreloader slow() {
        return NextPreloader(
          directory: Directory(temp.path),
          httpClient: MockClient.streaming((request, _) async {
            fetched.add(request.url);
            final body = bodies[request.url.path] = StreamController();
            return http.StreamedResponse(body.stream, 200);
          }),
        );
      }

      /// Waits for the fetch of [path] to read its body (files are real IO).
      Future<StreamController<List<int>>> reading(String path) async {
        while (true) {
          final body = bodies[path];
          if (body != null && body.hasListener) return body;
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
      }

      test(
        'stops when cancelled, keeps no file, and can start again',
        () async {
          final next = slow();
          next.prepare(_item('a'));
          final body = await reading('/a.MP3');
          body.add([1]);
          expect(next.fetching, _item('a'));

          final fetch = next.pending;
          next.cancel();
          await fetch;

          expect(next.fetching, isNull);
          expect(next.fileFor(_item('a')), isNull);
          expect(files(), isEmpty);
          expect(body.hasListener, isFalse); // The connection is closed.
          next.prepare(_item('a'));
          expect(next.fetching, _item('a')); // Not seen as failed.
        },
      );

      test(
        'stops at once when the server does not connect',
        () async {
          final never = Completer<http.StreamedResponse>();
          final next = NextPreloader(
            directory: Directory(temp.path),
            httpClient: MockClient.streaming((_, _) => never.future),
          );
          next.prepare(_item('a'));
          final fetch = next.pending ?? fail('The fetch has begun');
          await pumpEventQueue();

          next.cancel();
          // Well before the 30 s of the client.
          await fetch.timeout(const Duration(seconds: 5));
          expect(files(), isEmpty);
        },
      );

      test(
        'cancelled, then asked for again at once: the cut file is not the '
        'episode',
        () async {
          final next = slow();
          next.prepare(_item('a'));
          final cut = await reading('/a.MP3');
          cut.add([1]);
          final first = next.pending;
          bodies.clear();

          next.cancel();
          next.prepare(_item('a'));
          await first;
          expect(next.fileFor(_item('a')), isNull);
          expect(next.fetching, _item('a'));

          final whole = await reading('/a.MP3');
          whole.add([1, 2, 3]);
          await whole.close();
          await next.pending;
          final url = next.fileFor(_item('a')) ?? fail('The file is fetched');
          expect(
            File.fromUri(url.value).readAsBytesSync(),
            [1, 2, 3],
          );
        },
      );

      test(
        'stops when another episode is asked for',
        () async {
          final next = slow();
          next.prepare(_item('a'));
          final a = await reading('/a.MP3');
          final first = next.pending;

          next.prepare(_item('b'));
          await first;
          expect(a.hasListener, isFalse);
          final b = await reading('/b.MP3');
          b.add([2]);
          await b.close();
          await next.pending;

          expect(next.fileFor(_item('a')), isNull);
          expect(next.fileFor(_item('b')), isNotNull);
          expect(files(), hasLength(1));
        },
      );
    },
  );
}

PodcastEpisode _item(String idText) {
  return PodcastEpisode(
    _podcast,
    Episode(
      audioUrl: AudioUrl(
        Uri.parse(
          'https://cdn.example.com/$idText.MP3?token=x',
        ),
      ),
      guid: EpisodeId(idText),
      title: 'Episode $idText',
    ),
  );
}
