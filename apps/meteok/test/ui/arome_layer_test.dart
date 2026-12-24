import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/rain/arome.dart';
import 'package:meteok/src/ui/arome_layer.dart';

import '../blank_tiles.dart';

/// The disk cache, in memory.
class _Cache implements MapCachingProvider {
  final images = <String, CachedMapTile>{};

  @override
  bool get isSupported => true;

  @override
  Future<CachedMapTile?> getTile(String url) async => images[url];

  @override
  Future<void> putTile({
    required CachedMapTileMetadata metadata,
    required String url,
    Uint8List? bytes,
  }) async => images[url] = (bytes: bytes!, metadata: metadata);
}

void main() {
  final address = Uri.parse('https://example.com/rain');

  /// Loads an image as a layer does. False when it fails.
  Future<bool> load(
    WidgetTester tester,
    _Cache cache,
    http.Response Function(http.Request) answer, {
    int reading = 0,
  }) async {
    bool? loaded;
    final client = AromeClient(
      MockClient((request) async => answer(request)),
      key: PortalKey.tryParse('a-key')!,
    );
    AromeImage(address, cache: cache, client: client, reading: reading)
        .resolve(ImageConfiguration.empty)
        .addListener(
          ImageStreamListener((image, _) {
            image.dispose();
            loaded = true;
          }, onError: (_, _) => loaded = false),
        );
    for (var i = 0; i < 10 && loaded == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    return loaded!;
  }

  testWidgets('the image stays 1 hour on the disk', (tester) async {
    final cache = _Cache();
    var asked = 0;
    http.Response answer(http.Request request) {
      asked++;
      return blankRain(request);
    }

    final before = DateTime.timestamp();
    expect(await load(tester, cache, answer), isTrue);
    final kept = cache.images['$address']!;
    final length = kept.metadata.staleAt.difference(before);
    expect(length.inMinutes, inInclusiveRange(59, 60));
    expect(await load(tester, cache, answer, reading: 1), isTrue);
    expect(asked, 1);

    cache.images['$address'] = (
      bytes: kept.bytes,
      metadata: CachedMapTileMetadata(
        etag: null,
        lastModified: null,
        staleAt: before.subtract(const Duration(seconds: 1)),
      ),
    );
    expect(await load(tester, cache, answer, reading: 2), isTrue);
    expect(asked, 2);
  });

  testWidgets('a part of an image on the disk is loaded again', (tester) async {
    final cache = _Cache();
    expect(await load(tester, cache, blankRain), isTrue);
    final (:bytes, :metadata) = cache.images['$address']!;
    cache.images['$address'] = (
      bytes: bytes.sublist(0, bytes.length ~/ 2),
      metadata: metadata,
    );
    expect(await load(tester, cache, blankRain, reading: 1), isTrue);
    expect(cache.images['$address']!.bytes, bytes);
  });

  testWidgets('an error is not kept, and the key is not on the disk', (
    tester,
  ) async {
    final cache = _Cache();
    expect(
      await load(tester, cache, (_) => http.Response('<error/>', 200)),
      isFalse,
    );
    expect(cache.images, isEmpty);
    expect(await load(tester, cache, blankRain), isTrue);
    expect(cache.images.keys.single, isNot(contains('a-key')));
  });
}
