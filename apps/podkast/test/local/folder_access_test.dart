import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/local/folder_access.dart';
import 'package:podkast/src/local/folder_failure.dart';
import 'package:podkast/src/local/opened_file.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/models/paths.dart';
import 'package:podkast/src/models/versions.dart';
import 'package:shared_result/testing.dart';

/// A [file], with the [descriptor] that Android gives.
extension type const _OpenFile._(
  ({int descriptor, RandomAccessFile file}) _value,
) {
  const _OpenFile({
    required int descriptor,
    required RandomAccessFile file,
  }) : this._((descriptor: descriptor, file: file));

  int get descriptor {
    return _value.descriptor;
  }

  RandomAccessFile get file {
    return _value.file;
  }
}

const _root = '/storage/emulated/0/Podcasts';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const access = AndroidFolderAccess();
  final calls = <List<Object?>>[];

  /// What Android answers on [channel].
  void answer(
    String channel,
    Object? Function() result,
  ) {
    calls.clear();
    final method = MethodChannel(channel);
    messenger.setMockMethodCallHandler(
      method,
      (call) async {
        calls.add([call.method, call.arguments]);
        return result();
      },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(method, null));
  }

  /// A descriptor of [file], as Android gives it: the address of the file is
  /// the only link to it in `/proc`.
  _OpenFile descriptorOf(File file) {
    final path = file.absolute.path;
    final open = file.openSync();
    final link = Directory('/proc/self/fd').listSync(followLinks: false).whereType<Link>().lastWhere((link) {
      try {
        return link.targetSync() == path;
      } on FileSystemException {
        return false;
      }
    });
    return _OpenFile(
      descriptor: int.parse(link.path.split('/').last),
      file: open,
    );
  }

  test(
    'an address is the one that Android makes',
    () {
      expect(
        '${access.audioUrlOf(RootFolder(_root), FilePath("$_root/L'été (1)/a & b.mp3"))}',
        'content://com.android.externalstorage.documents/tree/'
            "primary%3APodcasts/document/primary%3APodcasts%2FL'%C3%A9t%C3%A9%20(1)"
            '%2Fa%20%26%20b.mp3',
      );
    },
  );

  test(
    'the storage of another user of the phone',
    () {
      const root = '/storage/emulated/10/Podcasts';
      expect(
        access.audioUrlOf(
          RootFolder(root),
          FilePath('$root/a.mp3'),
        ),
        access.audioUrlOf(
          RootFolder(_root),
          FilePath('$_root/a.mp3'),
        ),
      );
    },
  );

  test(
    'the files of the folder',
    () async {
      answer(
        'podkast/folder',
        () => [
          {'modified': 1000, 'path': '$_root/A/ep.mp3', 'size': 3},
        ],
      );
      expect(
        valueOf(
          await access.files(
            RootFolder(_root),
            ShowFolder(_root),
            recursive: true,
          ),
        ),
        [
          FolderFile(
            modified: DateTime.fromMillisecondsSinceEpoch(1000),
            path: FilePath('$_root/A/ep.mp3'),
            sizeInBytes: ByteSize(3),
          ),
        ],
      );
      expect(
        calls,
        [
          [
            'files',
            {'path': _root, 'recursive': true, 'root': _root},
          ],
        ],
      );
    },
  );

  test(
    'a folder gone, or refused, is missing',
    () async {
      for (final code in ['missing', 'refused']) {
        answer(
          'podkast/folder',
          () => throw PlatformException(code: code),
        );
        expect(
          failureOf(
            await access.files(
              RootFolder(_root),
              ShowFolder(_root),
              recursive: true,
            ),
          ),
          isA<FolderMissing>(),
        );
      }
      answer(
        'podkast/folder',
        () => throw PlatformException(code: 'failed'),
      );
      expect(
        failureOf(
          await access.files(
            RootFolder(_root),
            ShowFolder(_root),
            recursive: true,
          ),
        ),
        isA<FolderCallFailed>(),
      );
    },
  );

  test(
    'a file reads by its descriptor as by its path',
    () async {
      final file = File('test/fixtures/tagged.mp3');
      final _OpenFile(:descriptor, file: open) = descriptorOf(file);
      addTearDown(open.closeSync);
      answer('podkast/folder', () => [descriptor, -1]);
      final url = access.audioUrlOf(
        RootFolder(_root),
        FilePath('$_root/ep.mp3'),
      );

      final [opened, closed] = valueOf(await access.open([url, url]));
      expect(closed, isNull);
      final bytes = file.readAsBytesSync();
      if (opened == null) fail('The file has a descriptor');
      final reader = opened.openSync();
      expect(reader.lengthSync(), bytes.length);
      expect(
        reader.readSync(10),
        bytes.sublist(0, 10),
      );
      reader.setPositionSync(100);
      final buffer = Uint8List(8);
      expect(reader.readIntoSync(buffer, 4), 4);
      expect(
        buffer.sublist(4),
        bytes.sublist(100, 104),
      );
      expect(reader.positionSync(), 104);
      // A second reader starts at the start.
      expect(
        opened.openSync().readByteSync(),
        bytes.first,
      );
      // A broken tag asks for too much.
      expect(
        reader.readSync(1 << 30),
        hasLength(bytes.length - 104),
      );
      expect(reader.readByteSync(), -1);
      expect(reader.readSync(5), isEmpty);
    },
  );

  test(
    'a file of the app has no descriptor to close',
    () {
      closeOpened([null, File('test/fixtures/untagged.mp3')]);
    },
  );

  test(
    'an image is read again only when its version changed',
    () async {
      final url = Uri.parse('content://folder/cover.jpg');
      answer(
        'podkast/folder',
        () => {
          'bytes': Uint8List.fromList([1]),
          'version': '1-2',
        },
      );
      final read = valueOf(await access.readImage(ArtworkUrl(url)));
      expect(read.bytes, [1]);
      expect(read.version, '1-2');

      answer(
        'podkast/folder',
        () => {'version': '1-2'},
      );
      final again = valueOf(
        await access.readImage(
          ArtworkUrl(url),
          known: ImageVersion('1-2'),
        ),
      );
      expect(
        (again.bytes, again.version),
        (null, '1-2'),
      );
      expect(
        calls,
        [
          [
            'read',
            {'known': '1-2', 'url': '$url'},
          ],
        ],
      );
    },
  );

  test(
    'the picker opens at the current folder, or at Podcasts',
    () async {
      answer(
        'podkast/folder_picker',
        () => '/music/Other',
      );
      expect(
        valueOf(await access.pick(initialDirectory: RootFolder('/music'))),
        '/music/Other',
      );
      valueOf(await access.pick());
      expect(
        calls,
        [
          [
            'pick',
            {'current': '/music'},
          ],
          [
            'pick',
            {'current': _root},
          ],
        ],
      );
    },
  );
}
