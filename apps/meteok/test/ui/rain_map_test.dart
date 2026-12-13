import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteok/src/providers.dart';

void main() {
  test('a map that goes does not stop the tiles of the next one', () async {
    final container = ProviderContainer.test(
      overrides: [
        httpClientProvider.overrideWithValue(
          MockClient((_) async => http.Response('a tile', 200)),
        ),
        tileCacheProvider.overrideWithValue(const DisabledMapCachingProvider()),
      ],
    );
    final tiles = container.read(mapTilesProvider);
    // As TileLayer does when it leaves the screen.
    tiles.dispose();
    final dynamic image = tiles.getImageWithCancelLoadingSupport(
      const TileCoordinates(256, 184, 9),
      TileLayer(urlTemplate: 'https://example.com/{z}/{x}/{y}.png'),
      Completer<void>().future,
    );
    // flutter_map does not export the type of the image.
    // ignore: avoid_dynamic_calls
    final client = image.httpClient as http.Client;
    final tile = await client.get(Uri.parse('https://example.com/9/256/184'));
    expect(tile.body, 'a tile');
  });
}
