import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/paths.dart';

void main() {
  final content = Uri.parse('content://folder/document/a');
  final file = Uri.parse('file:///music/a');
  final ftp = Uri.parse('ftp://example.com/a');
  final web = Uri.parse('https://example.com/a');

  test(
    'an image or an audio file: online, of the app or of the folder',
    () {
      for (final url in [content, file, web]) {
        expect(ArtworkUrl(url).value, url);
        expect(ArtworkUrl.tryParse('$url'), url);
        expect(AudioUrl(url).value, url);
        expect(AudioUrl.tryParse('$url'), url);
      }
      for (final text in [null, '', 'cover.jpg', '$ftp', 'http://[']) {
        expect(
          ArtworkUrl.tryParse(text),
          isNull,
          reason: text,
        );
        expect(
          AudioUrl.tryParse(text),
          isNull,
          reason: text,
        );
      }
      expect(
        () => ArtworkUrl(ftp),
        throwsArgumentError,
      );
      expect(() => AudioUrl(ftp), throwsArgumentError);
    },
  );

  test(
    'where an image or an audio file is',
    () {
      expect(ArtworkUrl(content).isInFolder, isTrue);
      expect(ArtworkUrl(file).isInFolder, isFalse);
      expect(ArtworkUrl(file).isOnDevice, isTrue);
      expect(ArtworkUrl(web).isOnDevice, isFalse);
      expect(AudioUrl(content).isFile, isFalse);
      expect(AudioUrl(content).isOnDevice, isTrue);
      expect(AudioUrl(file).isFile, isTrue);
      expect(AudioUrl(web).isOnDevice, isFalse);
    },
  );

  test(
    'the chapters are online',
    () {
      expect(ChaptersUrl(web).value, web);
      expect(ChaptersUrl.tryParse('$web'), web);
      expect(ChaptersUrl.tryParse('$file'), isNull);
      expect(
        () => ChaptersUrl(file),
        throwsArgumentError,
      );
    },
  );

  test(
    'a feed is online, or a folder of the device',
    () {
      expect(FeedUrl.tryParse('$web'), web);
      expect(FeedUrl(web).folder, isNull);
      expect(FeedUrl(web).isFolder, isFalse);
      expect(
        FeedUrl.tryParse('file:///music/Show/')?.isFolder,
        isTrue,
      );
      expect(
        FeedUrl(Uri.directory('/music/Show')).folder,
        FolderUrl.ofShow(ShowFolder('/music/Show')),
      );
      for (final text in [null, '', 'example.com/feed', '$content', '$ftp']) {
        expect(
          FeedUrl.tryParse(text),
          isNull,
          reason: text,
        );
      }
      expect(
        () => FeedUrl(content),
        throwsArgumentError,
      );
    },
  );

  test(
    'a folder ends with a slash, and holds what is in it',
    () {
      final music = FolderUrl.ofShow(ShowFolder('/music'));
      expect(music.value, Uri.parse('file:///music/'));
      expect(music.feed, music.value);
      expect(music.holds(file), isTrue);
      expect(
        music.holds(Uri.parse('file:///music2/a')),
        isFalse,
      );
      expect(
        FolderUrl.tryParse('file:///music/'),
        music,
      );
      expect(music.show, '/music');
      expect(AudioUrl(file).file, '/music/a');
      expect(
        AudioUrl.ofFile(FilePath('/music/a')),
        file,
      );
      expect(AudioUrl(web).file, isNull);
      for (final text in [
        null,
        'file:///',
        'file:///music',
        'file://host/music/',
        '$web/',
      ]) {
        expect(
          FolderUrl.tryParse(text),
          isNull,
          reason: text,
        );
      }
      expect(
        () => FolderUrl(file),
        throwsArgumentError,
      );
      expect(
        () => FolderUrl(web),
        throwsArgumentError,
      );
    },
  );
}
