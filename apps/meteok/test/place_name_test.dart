import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/place_name.dart';
import 'package:meteok/src/rain/source_error.dart';

import 'places.dart';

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

  group('the search of a town', () {
    Future<List<Town>> search(String body, {int status = 200}) => searchTowns(
      'bord',
      MockClient(
        (_) async => http.Response(
          body,
          status,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );

    test('each town, with its department and its middle', () async {
      final towns = await search(
        '[{"nom":"Bordeaux","centre":{"type":"Point",'
        '"coordinates":[-0.5848,44.8624]},"codeDepartement":"33"},'
        '{"nom":"Bords","centre":{"type":"Point",'
        '"coordinates":[-0.7824,45.8956]}}]',
      );
      expect(towns, [
        Town(
          department: '33',
          name: 'Bordeaux',
          place: Place(latitude: 44.8624, longitude: -0.5848),
        ),
        Town(
          department: null,
          name: 'Bords',
          place: Place(latitude: 45.8956, longitude: -0.7824),
        ),
      ]);
    });

    test('a town with no middle is not a place', () async {
      expect(await search('[{"nom":"Nowhere"}]'), isEmpty);
    });

    test('an error is not an empty list: the screen tells it', () async {
      await expectLater(search('', status: 500), throwsA(isA<SourceError>()));
      await expectLater(search('{}'), throwsFormatException);
    });

    test('the request has the name, the largest towns first', () async {
      late Uri asked;
      await searchTowns(
        'bord',
        MockClient((request) async {
          asked = request.url;
          return http.Response('[]', 200);
        }),
      );
      expect(asked.host, 'geo.api.gouv.fr');
      expect(asked.queryParameters, {
        'boost': 'population',
        'fields': 'centre,codeDepartement,nom',
        'limit': '10',
        'nom': 'bord',
      });
    });
  });
}
