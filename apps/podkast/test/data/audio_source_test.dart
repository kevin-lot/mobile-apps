import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/data/audio_source.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';

void main() {
  HostName? host(String url) {
    return audioHost(AudioUrl(Uri.parse(url)));
  }

  test(
    'the host of a plain URL, without www.',
    () {
      expect(
        host('https://audio.audiomeans.fr/file/Kx/842.mp3?_=1&ps=9f'),
        'audio.audiomeans.fr',
      );
      expect(
        host('https://WWW.Example.com/a.mp3'),
        'example.com',
      );
    },
  );

  test(
    'past measurement redirects, even chained',
    () {
      expect(
        host('https://dts.podtrac.com/redirect.mp3/media.example.com/a.mp3'),
        'media.example.com',
      );
      expect(
        host('https://chtbl.com/track/ABC12/op3.dev/e/traffic.libsyn.com/show/a.mp3'),
        'traffic.libsyn.com',
      );
      expect(
        host('https://pdst.fm/e/www.buzzsprout.com/123/456.mp3'),
        'buzzsprout.com',
      );
    },
  );

  test(
    'a file name with dots is not a host',
    () {
      expect(
        host('https://api.spreaker.com/download/episode/7/show.final.mp3'),
        'api.spreaker.com',
      );
    },
  );

  test(
    'a URL without a path gives its host',
    () {
      expect(
        host('https://example.com'),
        'example.com',
      );
      expect(
        host('https://www.example.com?f=1'),
        'example.com',
      );
      expect(
        host('https://example.com/'),
        'example.com',
      );
    },
  );

  test(
    'a file has no host',
    () => expect(host('file:///a.mp3'), isNull),
  );

  test(
    'hosts by episode count, the most used first',
    () {
      Episode episode(String url) {
        return Episode(
          audioUrl: AudioUrl(Uri.parse(url)),
          guid: EpisodeId(url),
          title: url,
        );
      }

      expect(
        audioHosts([
          episode('https://old.example.com/1.mp3'),
          episode('https://cdn.host.fr/2.mp3'),
          episode('https://cdn.host.fr/3.mp3'),
        ]),
        [
          HostCount(
            episodes: 2,
            host: HostName('cdn.host.fr'),
          ),
          HostCount(
            episodes: 1,
            host: HostName('old.example.com'),
          ),
        ],
      );
    },
  );
}
