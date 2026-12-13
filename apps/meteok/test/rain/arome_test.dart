import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:meteok/src/portal_key.dart';
import 'package:meteok/src/rain/arome.dart';

import '../blank_tiles.dart';

void main() {
  final key = PortalKey.of('a-key')!;

  test('the steps: the quarter of now, 3 before it and 3 after it', () {
    final steps = aromePiSteps(DateTime.utc(2026, 12, 11, 22, 47, 30));
    expect(steps, [
      DateTime.utc(2026, 12, 11, 22),
      DateTime.utc(2026, 12, 11, 22, 15),
      DateTime.utc(2026, 12, 11, 22, 30),
      DateTime.utc(2026, 12, 11, 22, 45),
      DateTime.utc(2026, 12, 11, 23),
      DateTime.utc(2026, 12, 11, 23, 15),
      DateTime.utc(2026, 12, 11, 23, 30),
    ]);
    expect(steps.every((step) => step.isUtc), isTrue);
  });

  test('now on a quarter is its own step, also over midnight', () {
    final steps = aromePiSteps(DateTime.utc(2026, 12, 11, 23, 45));
    expect(steps.first, DateTime.utc(2026, 12, 11, 23));
    expect(steps[3], DateTime.utc(2026, 12, 11, 23, 45));
    expect(steps.last, DateTime.utc(2026, 12, 12, 0, 30));
  });

  test('the image: the rain layer at the time, latitude first', () {
    final address = aromeImage(
      AromeModel.aromePi,
      north: const LatLng(49.2, 2.9),
      south: const LatLng(48.5, 1.8),
      time: DateTime.utc(2026, 12, 11, 23, 15),
      width: 800,
    );
    expect(address.host, 'public-api.meteofrance.fr');
    expect(address.path, endsWith('/GetMap'));
    expect(address.queryParameters, {
      'bbox': '48.5,1.8,49.2,2.9',
      'crs': 'EPSG:4326',
      'format': 'image/png',
      'height': '509',
      'layers': 'TOTAL_PRECIPITATION_RATE__GROUND_OR_WATER_SURFACE',
      'request': 'GetMap',
      'service': 'WMS',
      'styles': 'RFLCTVT_MAX__GROUND__SHADING',
      'time': '2026-12-11T23:15:00Z',
      'transparent': 'true',
      'version': '1.3.0',
      'width': '800',
    });
  });

  test('the pixels are square in degrees: the WMS fills the image', () {
    // The map of a phone at Bordeaux: 364 × 280 on the screen.
    final address = aromeImage(
      AromeModel.aromePi,
      north: const LatLng(45.07, -0.08),
      south: const LatLng(44.6, -1.08),
      time: DateTime.utc(2026, 12, 11, 23, 15),
      width: 728,
    );
    expect(address.queryParameters['width'], '728');
    expect(address.queryParameters['height'], '342');
  });

  test('a thin zone keeps one pixel of height', () {
    final address = aromeImage(
      AromeModel.aromePi,
      north: const LatLng(44.01, 1),
      south: const LatLng(44, 0),
      time: DateTime.utc(2026, 12, 11, 23, 15),
      width: 10,
    );
    expect(address.queryParameters['height'], '1');
  });

  test('a local time goes to the WMS in UTC', () {
    final time = DateTime.utc(2026, 12, 11, 23, 15).toLocal();
    final address = aromeImage(
      AromeModel.aromePi,
      north: const LatLng(1, 1),
      south: const LatLng(0, 0),
      time: time,
      width: 1,
    );
    expect(address.queryParameters['time'], '2026-12-11T23:15:00Z');
  });

  test('a refused connection: a new try gets the image', () async {
    var tries = 0;
    final client = AromeClient(
      MockClient((request) async {
        tries++;
        if (tries == 1) throw http.ClientException('Connection refused');
        return blankRain(request);
      }),
      key: key,
    );
    expect(await client.image(Uri.parse('https://example.com')), isNotEmpty);
    expect(tries, 2);
  });

  test('an image that is cut or empty is not an image', () async {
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
      await expectLater(
        client.image(Uri.parse('https://example.com')),
        throwsFormatException,
      );
    }
  });

  test('an error as a text, with the status 200, is not an image', () async {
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
    await expectLater(
      client.image(Uri.parse('https://example.com')),
      throwsFormatException,
    );
  });

  test('a refused key: 401 or 403 only', () async {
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
      for (final model in AromeModel.values) {
        expect(await client.refusesKey(model, DateTime(2026)), refused);
      }
    }
  });

  test('a key can open AROME-PI and not AROME', () async {
    final client = AromeClient(
      MockClient(
        (request) async => http.Response(
          '',
          request.url.path.startsWith('/public/aromepi/') ? 200 : 403,
        ),
      ),
      key: key,
    );
    final now = DateTime.utc(2026, 12, 11, 22, 47);
    expect(await client.refusesKey(AromeModel.aromePi, now), isFalse);
    expect(await client.refusesKey(AromeModel.arome, now), isTrue);
  });

  test('AROME: its own address, layer and style', () {
    final address = aromeImage(
      AromeModel.arome,
      north: const LatLng(49.2, 7.8),
      south: const LatLng(40.5, -8.9),
      time: DateTime.utc(2026, 12, 13, 11),
      width: 760,
    );
    expect(
      address.path,
      '/public/arome/1.0/wms/MF-NWP-HIGHRES-AROME-001-FRANCE-WMS/GetMap',
    );
    expect(
      address.queryParameters,
      containsPair('layers', 'REFLECTIVITY_MAX_DBZ__GROUND_OR_WATER_SURFACE'),
    );
    expect(address.queryParameters, containsPair('styles', ''));
    expect(
      address.queryParameters,
      containsPair('time', '2026-12-13T11:00:00Z'),
    );
  });

  test('the step of a time: the hour of AROME, the quarter of AROME-PI', () {
    final time = DateTime.utc(2026, 12, 11, 22, 47, 30);
    expect(AromeModel.arome.stepOf(time), DateTime.utc(2026, 12, 11, 22));
    expect(AromeModel.aromePi.stepOf(time), DateTime.utc(2026, 12, 11, 22, 45));
  });
}
