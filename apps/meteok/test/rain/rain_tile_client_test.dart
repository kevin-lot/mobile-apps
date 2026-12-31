import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteok/src/rain/rain_tile_client.dart';
import 'package:meteok/src/rain/source_failure.dart';

void main() {
  final address = Uri.parse('https://example.com/tile');

  test(
    'a closed connection is a visible error, at any time',
    () async {
      final atStart = RainTileClient(
        MockClient(
          (_) async => throw http.ClientException('Connection closed'),
        ),
      );
      await expectLater(
        atStart.get(address),
        throwsA(isA<SourceUnreachable>()),
      );
      final inTheImage = RainTileClient(
        MockClient.streaming(
          (_, _) async => http.StreamedResponse(
            Stream.error(
              http.ClientException(
                'Connection closed',
              ),
            ),
            200,
          ),
        ),
      );
      await expectLater(
        inTheImage.get(address),
        throwsA(isA<SourceUnreachable>()),
      );
    },
  );

  test(
    'a stopped request and an answer do not change',
    () async {
      final stopped = RainTileClient(
        MockClient(
          (_) async => throw http.RequestAbortedException(),
        ),
      );
      await expectLater(
        stopped.get(address),
        throwsA(isA<http.RequestAbortedException>()),
      );
      final works = RainTileClient(
        MockClient(
          (_) async => http.Response('a tile', 200),
        ),
      );
      expect(
        (await works.get(address)).body,
        'a tile',
      );
    },
  );
}
