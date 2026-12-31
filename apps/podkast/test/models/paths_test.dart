import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/paths.dart';

void main() {
  final root = RootFolder('/music/Podcasts');

  test(
    'a file name has no slash, and at most 255 bytes',
    () {
      expect(FileName('a.MP3').value, 'a.MP3');
      expect(FileName.tryParse('a' * 255), 'a' * 255);
      for (final name in ['', '.', '..', 'a/b', 'a' * 256, 'é' * 128]) {
        expect(
          FileName.tryParse(name),
          isNull,
          reason: name,
        );
        expect(
          () => FileName(name),
          throwsArgumentError,
          reason: name,
        );
      }
    },
  );

  test(
    'the parts of a file name',
    () {
      expect(
        FileName('Ep 1.v2.MP3').extension,
        '.mp3',
      );
      expect(
        FileName('Ep 1.v2.MP3').withoutExtension,
        'Ep 1.v2',
      );
      expect(FileName('.podkast').extension, '');
      expect(FileName('.podkast').isHidden, isTrue);
      expect(FileName('podkast').isHidden, isFalse);
      expect(
        FileName('COVER.jpg').key,
        FileName('cover.JPG').key,
      );
    },
  );

  test(
    'the path of a file starts with a slash, and ends with a name',
    () {
      expect(FilePath('/music/a.mp3').name, 'a.mp3');
      for (final path in ['', '/', 'a.mp3', '/music/', '/music/..']) {
        expect(
          FilePath.tryParse(path),
          isNull,
          reason: path,
        );
        expect(
          () => FilePath(path),
          throwsArgumentError,
          reason: path,
        );
      }
    },
  );

  test(
    'the slash at the end of a folder goes',
    () {
      expect(RootFolder('/music/Podcasts/'), root);
      expect(
        ShowFolder('/music/Show/'),
        ShowFolder('/music/Show'),
      );
      for (final path in [null, '', '/', '//', 'music', '/music//']) {
        expect(
          RootFolder.tryParse(path),
          isNull,
          reason: path,
        );
        expect(
          ShowFolder.tryParse(path),
          isNull,
          reason: path,
        );
      }
      expect(
        () => RootFolder('music'),
        throwsArgumentError,
      );
      expect(
        () => ShowFolder('/'),
        throwsArgumentError,
      );
    },
  );

  test(
    'the show of a file of the root',
    () {
      final show = root.show(FileName('Show'));
      expect(show, '/music/Podcasts/Show');
      expect(show.name, 'Show');
      expect(
        root.showOf(FilePath('/music/Podcasts/Show/a.mp3')),
        show,
      );
      expect(
        root.showOf(
          FilePath(
            '/music/Podcasts/Show/CD1/a.mp3',
          ),
        ),
        show,
      );
      expect(
        root.showOf(FilePath('/music/Podcasts/a.mp3')),
        root.looseFiles,
      );
      expect(
        root.showOf(FilePath('/music/Podcasts2/a.mp3')),
        isNull,
      );
      expect(
        show.hasDirectly(show.file(FileName('a.mp3'))),
        isTrue,
      );
      expect(
        show.hasDirectly(FilePath('$show/CD1/a.mp3')),
        isFalse,
      );
    },
  );
}
