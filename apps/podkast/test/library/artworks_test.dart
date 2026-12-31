/// The copies of the artworks: the same rules online and on the device.
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/drift.dart' show Value;
import 'package:file/file.dart' as disk;
import 'package:file/local.dart' as disk;
import 'package:file/memory.dart' as disk;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:podkast/src/db/database.dart';
import 'package:podkast/src/library/artwork_files.dart';
import 'package:podkast/src/library/artworks.dart';
import 'package:podkast/src/library/cover_seeds.dart';
import 'package:podkast/src/library/freshness.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:shared_result/testing.dart';

import '../support/fake_folder.dart';
import '../support/fake_storage.dart';

/// An image that can change or go away: on a server, or in the folder.
extension type const _Source._(
  ({
    Duration maxAge,
    void Function(List<int> bytes) put,
    void Function() remove,
    Uri url,
  })
  _value,
) {
  const _Source({
    required Duration maxAge,
    required void Function(List<int> bytes) put,
    required void Function() remove,
    required Uri url,
  }) : this._((maxAge: maxAge, put: put, remove: remove, url: url));

  Duration get maxAge {
    return _value.maxAge;
  }

  void Function(List<int> bytes) get put {
    return _value.put;
  }

  void Function() get remove {
    return _value.remove;
  }

  Uri get url {
    return _value.url;
  }
}

class _Folder implements FileSystem {
  _Folder(
    this.path,
    this.files,
  );

  final disk.FileSystem files;
  final String path;

  @override
  Future<disk.File> createFile(String name) async {
    return files.file('$path/$name');
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory temp;
  late DateTime now;
  late AppDatabase db;
  late CoverSeeds seeds;
  late FakeFolderAccess podcasts;

  /// Where the copies are.
  late disk.FileSystem files;

  /// The requests to the server, with their `If-None-Match`.
  late List<String?> requests;
  List<int>? online;
  bool sendsVersions = true;

  /// The body stops before its end.
  var cut = false;
  var contentType = 'image/jpeg';

  http.StreamedResponse answer(
    Stream<List<int>> body,
    int status, {
    Map<String, String> headers = const {},
  }) {
    return http.StreamedResponse(body, status, headers: headers);
  }

  Artworks artworks() {
    return Artworks(
      clock: () => now,
      copies: CacheManager(
        Config(
          'test',
          fileService: ArtworkSource(
            clock: () => now,
            folder: podcasts,
            httpClient: MockClient.streaming((request, _) async {
              requests.add(request.headers['if-none-match']);
              final bytes = online;
              if (bytes == null) return answer(const Stream.empty(), 404);
              final version = '"$bytes"';
              if (sendsVersions && requests.last == version) {
                return answer(const Stream.empty(), 304);
              }
              return answer(
                cut ? Stream.error(const SocketException('cut')) : Stream.value(bytes),
                200,
                headers: {
                  'content-type': contentType,
                  if (sendsVersions) 'etag': version,
                },
              );
            }),
          ),
          fileSystem: _Folder('${temp.path}/copies', files),
          repo: NonStoringObjectProvider(),
        ),
      ),
      seeds: seeds,
    );
  }

  setUp(() async {
    temp = Directory.systemTemp.createTempSync('podkast_artworks_');
    Directory('${temp.path}/copies').createSync();
    now = DateTime(2026, 12, 14, 20);
    db = memoryDatabase();
    seeds = await CoverSeeds.load(db);
    podcasts = FakeFolderAccess();
    files = const disk.LocalFileSystem();
    requests = [];
    online = null;
    sendsVersions = true;
    cut = false;
    contentType = 'image/jpeg';
  });
  tearDown(() async {
    await db.close();
    temp.deleteSync(recursive: true);
  });

  _Source server() {
    return _Source(
      maxAge: MaxAge.onlineArtwork,
      put: (bytes) => online = bytes,
      remove: () => online = null,
      url: Uri.parse('https://example.com/cover.jpg'),
    );
  }

  _Source device() {
    final file = File('${temp.path}/cover.jpg');
    return _Source(
      maxAge: MaxAge.device,
      put: file.writeAsBytesSync,
      remove: file.deleteSync,
      url: file.uri,
    );
  }

  _Source folder() {
    const path = '/music/Show/cover.jpg';
    return _Source(
      maxAge: MaxAge.device,
      put: (bytes) => podcasts.images[path] = bytes,
      remove: () => podcasts.images.remove(path),
      url: FakeFolderAccess.addressOf(path),
    );
  }

  for (final (name, source) in [
    ('online', server),
    ('device', device),
    ('podcasts folder', folder),
  ]) {
    group(
      name,
      () {
        test(
          'the copy shows while it is fresh, then a new image',
          () async {
            final _Source(:maxAge, :put, :url) = source();
            final images = artworks();
            put([1]);
            expect(
              valueOf(await images.load(ArtworkUrl(url))),
              [1],
            );

            put([1, 2]);
            now = now.add(maxAge - const Duration(seconds: 1));
            await images.refresh(ArtworkUrl(url));
            expect(
              valueOf(await images.load(ArtworkUrl(url))),
              [1],
            );
            expect(images.revisionOf(ArtworkUrl(url)), 0);

            var told = 0;
            images.addListener(() => told++);
            now = now.add(const Duration(seconds: 1));
            await images.refresh(ArtworkUrl(url));
            expect(
              valueOf(await images.load(ArtworkUrl(url))),
              [1, 2],
            );
            expect(
              (images.revisionOf(ArtworkUrl(url)), told),
              (1, 1),
            );
          },
        );

        test(
          'a pull checks a fresh copy',
          () async {
            final _Source(:put, :url) = source();
            final images = artworks();
            put([1]);
            valueOf(await images.load(ArtworkUrl(url)));

            put([1, 2]);
            await images.refresh(ArtworkUrl(url), force: true);
            expect(
              valueOf(await images.load(ArtworkUrl(url))),
              [1, 2],
            );
          },
        );

        test(
          'the file of the copy: made, then checked when old',
          () async {
            final _Source(:maxAge, :put, :url) = source();
            final images = artworks();
            expect(
              await images.fileOf(ArtworkUrl(url)),
              isNull,
            );

            put([1]);
            final file = await images.fileOf(ArtworkUrl(url));
            expect(file?.readAsBytesSync(), [1]);

            put([1, 2]);
            now = now.add(maxAge);
            final newer = await images.fileOf(ArtworkUrl(url));
            expect(newer?.readAsBytesSync(), [1, 2]);
            // `audio_service` keeps the image of a path.
            expect(newer, isNot(file));
          },
        );

        test(
          'the same image: nothing changes',
          () async {
            final _Source(:maxAge, :put, :url) = source();
            final images = artworks();
            put([1]);
            valueOf(await images.load(ArtworkUrl(url)));

            now = now.add(maxAge);
            await images.refresh(ArtworkUrl(url));
            expect(images.revisionOf(ArtworkUrl(url)), 0);
          },
        );

        test(
          'the source is gone: the copy stays',
          () async {
            final _Source(:put, :remove, :url) = source();
            final images = artworks();
            put([1]);
            valueOf(await images.load(ArtworkUrl(url)));

            remove();
            await images.refresh(ArtworkUrl(url), force: true);
            expect(
              valueOf(await images.load(ArtworkUrl(url))),
              [1],
            );
          },
        );

        test(
          'a new image: its stored colour is forgotten',
          () async {
            final _Source(:put, :url) = source();
            await db
                .into(db.podcasts)
                .insert(
                  PodcastsCompanion.insert(
                    artworkUrl: Value('$url'),
                    feedUrl: 'https://example.com/feed.xml',
                    title: 'Show',
                  ),
                );
            final images = artworks();
            put([1]);
            valueOf(await images.load(ArtworkUrl(url)));
            await seeds.save(
              ArtworkUrl(url),
              const CoverSeed(0xFF336699),
            );

            await images.refresh(ArtworkUrl(url), force: true);
            expect(
              (await CoverSeeds.load(db))[ArtworkUrl(url)],
              const CoverSeed(0xFF336699),
            );

            put([1, 2]);
            await images.refresh(ArtworkUrl(url), force: true);
            expect(
              (await CoverSeeds.load(db))[ArtworkUrl(url)],
              isNull,
            );
            // Still shown until the new one is read.
            expect(
              seeds[ArtworkUrl(url)],
              const CoverSeed(0xFF336699),
            );
          },
        );
      },
    );
  }

  test(
    'an old copy shows at once, then it is checked',
    () async {
      final _Source(:maxAge, :put, :url) = server();
      final images = artworks();
      put([1]);
      valueOf(await images.load(ArtworkUrl(url)));

      put([2]);
      now = now.add(maxAge);
      final changed = expectLater(
        Stream<void>.periodic(const Duration(milliseconds: 5)).map((_) => images.revisionOf(ArtworkUrl(url))),
        emitsThrough(1),
      );
      expect(
        valueOf(await images.load(ArtworkUrl(url))),
        [1],
      );
      await changed;
      expect(
        valueOf(await images.load(ArtworkUrl(url))),
        [2],
      );
    },
  );

  test(
    'a server with no version: the same bytes are the same image',
    () async {
      final _Source(:put, :url) = server();
      sendsVersions = false;
      final images = artworks();
      put([1]);
      valueOf(await images.load(ArtworkUrl(url)));

      await images.refresh(ArtworkUrl(url), force: true);
      expect(requests, hasLength(2));
      expect(images.revisionOf(ArtworkUrl(url)), 0);
    },
  );

  test(
    'an unchanged image online costs a 304',
    () async {
      final _Source(:put, :url) = server();
      final images = artworks();
      put([1]);
      valueOf(await images.load(ArtworkUrl(url)));
      await images.refresh(ArtworkUrl(url), force: true);
      expect(requests, [null, '"[1]"']);
    },
  );

  test(
    'two checks at the same time: one change',
    () async {
      final _Source(:put, :url) = server();
      final images = artworks();
      put([1]);
      valueOf(await images.load(ArtworkUrl(url)));

      put([2]);
      await Future.wait([
        images.refresh(ArtworkUrl(url), force: true),
        images.refresh(ArtworkUrl(url), force: true),
      ]);
      expect(images.revisionOf(ArtworkUrl(url)), 1);
    },
  );

  test(
    'two widgets ask for a new image: one copy',
    () async {
      final _Source(:put, :url) = server();
      final images = artworks();
      put([1]);
      (await Future.wait([
        images.load(ArtworkUrl(url)),
        images.load(ArtworkUrl(url)),
      ])).forEach(valueOf);
      expect(requests, hasLength(1));
    },
  );

  test(
    'a copy of an old version, valid for one year: checked',
    () async {
      final _Source(:put, :url) = server();
      final images = artworks();
      put([1]);
      final today = now;
      now = today.add(const Duration(days: 365));
      valueOf(await images.load(ArtworkUrl(url)));

      now = today;
      put([2]);
      await images.refresh(ArtworkUrl(url));
      expect(
        valueOf(await images.load(ArtworkUrl(url))),
        [2],
      );
    },
  );

  test(
    'a page in place of the image: the copy stays',
    () async {
      final _Source(:put, :url) = server();
      final images = artworks();
      put([1]);
      valueOf(await images.load(ArtworkUrl(url)));

      put([2]);
      contentType = 'text/html; charset=utf-8';
      await images.refresh(ArtworkUrl(url), force: true);
      expect(
        valueOf(await images.load(ArtworkUrl(url))),
        [1],
      );
    },
  );

  test(
    'an image sent as text: shown',
    () async {
      final _Source(:put, :url) = server();
      put([1]);
      contentType = 'text/plain';
      expect(
        valueOf(await artworks().load(ArtworkUrl(url))),
        [1],
      );
    },
  );

  test(
    'a download that stops, with another type: the copy stays',
    () async {
      final _Source(:put, :url) = server();
      final images = artworks();
      put([1]);
      valueOf(await images.load(ArtworkUrl(url)));

      put([2]);
      contentType = 'image/png';
      cut = true;
      await images.refresh(ArtworkUrl(url), force: true);
      expect(
        valueOf(await images.load(ArtworkUrl(url))),
        [1],
      );
    },
  );

  test(
    'the system deleted the copy: the colour is read again',
    () async {
      final _Source(:put, :url) = server();
      put([1]);
      await seeds.save(
        ArtworkUrl(url),
        const CoverSeed(0xFF336699),
      );
      final images = artworks();
      valueOf(await images.load(ArtworkUrl(url)));
      expect(images.revisionOf(ArtworkUrl(url)), 1);
      expect(
        (await CoverSeeds.load(db))[ArtworkUrl(url)],
        isNull,
      );
    },
  );

  test(
    'a file that does not open leaves nothing in the cache',
    () async {
      final folder = Directory('${temp.path}/cover.jpg')..createSync();
      expect(
        failureOf(await artworks().load(ArtworkUrl(folder.uri))),
        isA<ArtworkNotRead>(),
      );
      expect(
        Directory('${temp.path}/copies').listSync(),
        isEmpty,
      );
    },
  );

  test(
    'the system deletes the copy during its read: no error',
    () async {
      var gone = false;
      files = disk.MemoryFileSystem(
        opHandle: (path, operation) {
          if (!gone || operation != disk.FileSystemOp.read) return;
          throw FileSystemException('gone', path);
        },
      )..directory('${temp.path}/copies').createSync(recursive: true);
      final _Source(:put, :url) = server();
      final images = artworks();
      put([1]);
      valueOf(await images.load(ArtworkUrl(url)));

      gone = true;
      put([1, 2]);
      await images.refresh(ArtworkUrl(url), force: true);
      expect(
        failureOf(await images.load(ArtworkUrl(url))),
        isA<ArtworkNotRead>(),
      );
      expect(
        await images.fileOf(ArtworkUrl(url)),
        isNotNull,
      );
    },
  );

  test(
    'an image never shown is not checked',
    () async {
      final _Source(:url) = server();
      await artworks().refresh(ArtworkUrl(url), force: true);
      expect(requests, isEmpty);
    },
  );

  test(
    'no image: a failure, and the next load tries again',
    () async {
      final _Source(:put, :url) = device();
      final images = artworks();
      expect(
        failureOf(await images.load(ArtworkUrl(url))),
        isA<ArtworkNotRead>(),
      );
      put([1]);
      expect(
        valueOf(await images.load(ArtworkUrl(url))),
        [1],
      );
    },
  );
}
