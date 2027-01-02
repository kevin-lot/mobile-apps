import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteok/src/api_key.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/temperature/temperature_client.dart';

import '../support/grib_fixture.dart';

void main() {
  test(
    'a grid goes with its last map',
    () async {
      final container = ProviderContainer.test(
        overrides: [
          clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 17, 10)),
          httpClientProvider.overrideWithValue(
            MockClient(
              (_) async => http.Response.bytes(gribGrid(), 200),
            ),
          ),
          portalKeyProvider.overrideWithValue(PortalKey.tryParse('a-key')),
        ],
        retry: (_, _) => null,
      );
      final wanted = TemperatureGridRequest(
        model: TemperatureModel.arome,
        time: DateTime.utc(2026, 12, 18, 12),
        zone: GridZone(
          east: Longitude(0.0),
          north: Latitude(45.0),
          south: Latitude(44.0),
          west: Longitude(-1.0),
        ),
      );
      final request = temperatureGridProvider(wanted);
      final map = container.listen(request, (_, _) {});
      await container.read(request.future);
      expect(container.read(request.exists), isTrue);
      map.close();
      await container.pump();
      expect(container.read(request.exists), isFalse);
    },
  );
}
