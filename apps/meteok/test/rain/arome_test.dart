import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/rain/arome.dart';
import 'package:meteok/src/rain/source_failure.dart';
import 'package:shared_result/testing.dart';

import '../support/blank_tiles.dart';

void main() {
  final key = PortalKey.tryParse('a-key') ?? (throw StateError('This key is correct'));

  test(
    'the image: the rain layer at the time, latitude first',
    () {
      final address = aromeImage(
        LatLngBounds(
          const LatLng(53.5, -5),
          const LatLng(55.4, 8),
        ),
        // A local time goes to the WMS in UTC.
        time: DateTime.utc(2026, 12, 11, 23, 15).toLocal(),
      );
      expect(
        address.host,
        'public-api.meteofrance.fr',
      );
      expect(
        address.path,
        '/public/arome/1.0/wms/MF-NWP-HIGHRES-AROME-001-FRANCE-WMS/GetMap',
      );
      expect(
        address.queryParameters,
        {
          'bbox': '53.5,-5.0,55.4,8.0',
          'crs': 'EPSG:4326',
          'format': 'image/png',
          // The pixels are square in degrees: the WMS fills the image.
          'height': '190',
          'layers': 'REFLECTIVITY_MAX_DBZ__GROUND_OR_WATER_SURFACE',
          'request': 'GetMap',
          'service': 'WMS',
          'styles': '',
          'time': '2026-12-11T23:15:00Z',
          'transparent': 'true',
          'version': '1.3.0',
          'width': '1300',
        },
      );
    },
  );

  test(
    'the zone covers the map, in full degrees',
    () {
      final zone = aromeZone(
        LatLngBounds(
          const LatLng(40.3, -9.1),
          const LatLng(49, 7.9),
        ),
      );
      expect(
        (zone?.south, zone?.west, zone?.north, zone?.east),
        (40, -10, 49, 8),
      );
    },
  );

  test(
    'the zone stays in the one of the model: the WMS refuses more',
    () {
      // Strasbourg on the largest map, then the whole model, then Montréal.
      final east = aromeZone(
        LatLngBounds(
          const LatLng(44.3, -0.6),
          const LatLng(52.5, 16.1),
        ),
      );
      expect(east?.east, 16);
      final all = aromeZone(
        LatLngBounds(
          const LatLng(30, -30),
          const LatLng(60, 30),
        ),
      );
      expect(
        (all?.south, all?.west, all?.north, all?.east),
        (37.5, -12, 55.4, 16),
      );
      expect(
        aromeZone(
          LatLngBounds(
            const LatLng(41, -82),
            const LatLng(49, -65),
          ),
        ),
        isNull,
      );
    },
  );

  test(
    'a refused connection: a new try gets the image',
    () async {
      var tries = 0;
      final client = AromeClient(
        MockClient((request) async {
          tries++;
          if (tries == 1) throw http.ClientException('Connection refused');
          return blankRain(request);
        }),
        key: key,
      );
      final image = await client.image(Uri.parse('https://example.com'));
      expect(valueOf(image), isNotEmpty);
      expect(tries, 2);
    },
  );

  test(
    'an image that is cut or empty is not an image',
    () async {
      final full = blankRain(http.Request('GET', Uri())).bodyBytes;
      for (final bytes in [<int>[], full.sublist(0, full.length - 4)]) {
        final client = AromeClient(
          MockClient(
            (_) async => http.Response.bytes(
              bytes,
              200,
              headers: {'content-type': 'image/png'},
            ),
          ),
          key: key,
        );
        final image = await client.image(Uri.parse('https://example.com'));
        expect(
          failureOf(image),
          isA<UnreadableAnswer>(),
        );
      }
    },
  );

  test(
    'an error as a text, with the status 200, is not an image',
    () async {
      final client = AromeClient(
        MockClient(
          (_) async => http.Response(
            '<ServiceExceptionReport/>',
            200,
            headers: {'content-type': 'text/xml'},
          ),
        ),
        key: key,
      );
      final image = await client.image(Uri.parse('https://example.com'));
      expect(
        failureOf(image),
        isA<UnreadableAnswer>(),
      );
    },
  );

  test(
    'a refused key: 401 or 403 only',
    () async {
      for (final (status, refused) in [
        (200, false),
        (401, true),
        (403, true),
        (500, false),
      ]) {
        final client = AromeClient(
          MockClient((_) async => http.Response('', status)),
          key: key,
        );
        expect(
          valueOf(await client.refusesKey(DateTime(2026))),
          refused,
        );
      }
    },
  );

  test(
    'the step of a time: its full hour, in UTC',
    () {
      final time = DateTime.utc(2026, 12, 11, 22, 47, 30);
      expect(
        aromeStep(time),
        DateTime.utc(2026, 12, 11, 22),
      );
      expect(
        aromeStep(time.toLocal()),
        DateTime.utc(2026, 12, 11, 22),
      );
    },
  );
}
