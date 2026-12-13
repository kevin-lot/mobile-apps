import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/place_name.dart';
import 'package:meteok/src/rain/source_error.dart';

void main() {
  Future<String?> town(String body, {int status = 200}) => townOf(
    bordeaux,
    MockClient(
      (_) async => http.Response(
        body,
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    ),
  );

  test('the name of the town, with its accents', () async {
    expect(await town('[{"nom":"Bègles","code":"33039"}]'), 'Bègles');
  });

  test('outside France, no name', () async {
    expect(await town('[]'), isNull);
  });

  test('an error is not a place without a name: the app asks again', () async {
    await expectLater(town('', status: 500), throwsA(isA<SourceError>()));
    await expectLater(town('{}'), throwsFormatException);
  });

  test('the request has the place, and no more', () async {
    late Uri asked;
    await townOf(
      bordeaux,
      MockClient((request) async {
        asked = request.url;
        return http.Response('[]', 200);
      }),
    );
    expect(asked.host, 'geo.api.gouv.fr');
    expect(asked.queryParameters, {
      'fields': 'nom',
      'lat': '44.8378',
      'lon': '-0.5792',
    });
  });
}
