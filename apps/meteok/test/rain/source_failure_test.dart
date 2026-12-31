import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/key_source.dart';
import 'package:meteok/src/rain/source_failure.dart';
import 'package:shared_result/testing.dart';

void main() {
  final address = Uri.parse('https://example.com/data');
  final keys = [?PortalKey.tryParse('a-key'), ?RainbowKey.tryParse('a-key')];

  test(
    'each key goes in the header of its source, not in the address',
    () async {
      for (final key in keys) {
        final asked = <http.Request>[];
        final client = MockClient((request) async {
          asked.add(request);
          return http.Response('data', 200);
        });
        valueOf(await bodyWithKey(key, client, address));
        expect(
          asked.single.headers[key.source.header],
          'a-key',
        );
        expect(asked.single.url, address);
      }
      expect(
        keys.map((key) => key.source),
        KeySource.values,
      );
    },
  );

  test(
    '401 and 403: the source refuses the key',
    () async {
      for (final key in keys) {
        for (final status in [401, 403]) {
          final client = MockClient((_) async => http.Response('', status));
          expect(
            failureOf(await bodyWithKey(key, client, address)),
            isA<KeyRefused>().having((e) => e.source, 'source', key.source),
          );
        }
      }
    },
  );

  test(
    'another status, or a source with no key: only the status',
    () async {
      MockClient answers(int status) {
        return MockClient((_) async => http.Response('', status));
      }

      expect(
        failureOf(await bodyWithKey(keys.first, answers(500), address)),
        isA<BadStatus>(),
      );
      expect(
        failureOf(await bodyOf(answers(401).get(address))),
        isA<BadStatus>(),
      );
    },
  );
}
