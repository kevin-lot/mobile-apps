import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteok/src/place_name.dart';
import 'package:meteok/src/rain/source_failure.dart';
import 'package:shared_result/result.dart';
import 'package:shared_result/testing.dart';

import 'support/places.dart';

void main() {
  Future<Result<TownName?, SourceFailure>> town(
    String body, {
    int status = 200,
  }) {
    return townOf(
      bordeaux,
      MockClient(
        (_) async => http.Response(
          body,
          status,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
  }

  test(
    'the name of the town, with its accents',
    () async {
      expect(
        valueOf(await town('[{"nom":"Bègles","code":"33039"}]'))?.value,
        'Bègles',
      );
    },
  );

  test(
    'a town with an empty name is an error',
    () async {
      expect(
        failureOf(await town('[{"nom":" "}]')),
        isA<UnreadableAnswer>(),
      );
    },
  );

  test(
    'outside France, no name',
    () async {
      expect(valueOf(await town('[]')), isNull);
    },
  );

  test(
    'an error is not a place without a name: the app asks again',
    () async {
      expect(
        failureOf(await town('', status: 500)),
        isA<BadStatus>(),
      );
      expect(
        failureOf(await town('{}')),
        isA<UnreadableAnswer>(),
      );
    },
  );

  test(
    'the request has the place, and no more',
    () async {
      late Uri asked;
      final name = await townOf(
        bordeaux,
        MockClient((request) async {
          asked = request.url;
          return http.Response('[]', 200);
        }),
      );
      expect(valueOf(name), isNull);
      expect(asked.host, 'geo.api.gouv.fr');
      expect(
        asked.queryParameters,
        {
          'fields': 'nom',
          'lat': '44.8378',
          'lon': '-0.5792',
        },
      );
    },
  );

  group(
    'the search of a town',
    () {
      Future<Result<List<Town>, SourceFailure>> search(
        String body, {
        int status = 200,
      }) {
        return searchTowns(
          'bord',
          MockClient(
            (_) async => http.Response(
              body,
              status,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        );
      }

      test(
        'each town, with its department and its middle',
        () async {
          final towns = await search(
            '[{"nom":"Bordeaux","centre":{"type":"Point",'
            '"coordinates":[-0.5848,44.8624]},"codeDepartement":"33"},'
            '{"nom":"Bords","centre":{"type":"Point",'
            '"coordinates":[-0.7824,45.8956]}}]',
          );
          expect(
            valueOf(towns),
            [
              Town(
                department: DepartmentCode('33'),
                name: TownName('Bordeaux'),
                place: placeAt(latitude: 44.8624, longitude: -0.5848),
              ),
              Town(
                department: null,
                name: TownName('Bords'),
                place: placeAt(latitude: 45.8956, longitude: -0.7824),
              ),
            ],
          );
        },
      );

      test(
        'a town with no middle is not a place',
        () async {
          expect(
            valueOf(await search('[{"nom":"Nowhere","centre":{"coordinates":[0,200]}}]')),
            isEmpty,
          );
          expect(
            valueOf(await search('[{"nom":"Nowhere"}]')),
            isEmpty,
          );
        },
      );

      test(
        'an error is not an empty list: the screen tells it',
        () async {
          expect(
            failureOf(await search('', status: 500)),
            isA<BadStatus>(),
          );
          expect(
            failureOf(await search('{}')),
            isA<UnreadableAnswer>(),
          );
        },
      );

      test(
        'the request has the name, the largest towns first',
        () async {
          late Uri asked;
          final towns = await searchTowns(
            'bord',
            MockClient((request) async {
              asked = request.url;
              return http.Response('[]', 200);
            }),
          );
          expect(valueOf(towns), isEmpty);
          expect(asked.host, 'geo.api.gouv.fr');
          expect(
            asked.queryParameters,
            {
              'boost': 'population',
              'fields': 'centre,codeDepartement,nom',
              'limit': '10',
              'nom': 'bord',
            },
          );
        },
      );
    },
  );
}
