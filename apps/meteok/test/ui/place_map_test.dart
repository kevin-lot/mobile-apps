import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/ui/base_map.dart';
import 'package:meteok/src/ui/place_map.dart';

void main() {
  Widget map(Place place, {double zoom = 9}) => ProviderScope(
    overrides: [baseMapStyleProvider.overrideWith((ref) async => null)],
    child: MaterialApp(
      home: PlaceMap(
        label: 'A map',
        layers: const [SizedBox()],
        place: place,
        under: const Text('Under'),
        zoom: zoom,
      ),
    ),
  );

  MapCamera camera(WidgetTester tester) =>
      MapCamera.of(tester.element(find.byType(BaseMapLayer)));

  testWidgets('the place is in the middle, to about 1 km', (tester) async {
    await tester.pumpWidget(map((latitude: 44.8378, longitude: -0.5792)));
    expect(camera(tester).center.latitude, 44.84);
    expect(camera(tester).center.longitude, -0.58);
    expect(camera(tester).zoom, 9);
    expect(find.text('Under'), findsOneWidget);
    expect(find.bySemanticsLabel('A map'), findsOneWidget);
  });

  testWidgets('the map moves with a new place, not with its noise', (
    tester,
  ) async {
    await tester.pumpWidget(map((latitude: 48.86, longitude: 2.35)));
    await tester.pumpWidget(map((latitude: 48.861, longitude: 2.351)));
    await tester.pump();
    expect(camera(tester).center.latitude, 48.86);
    await tester.pumpWidget(map((latitude: 44.84, longitude: -0.58)));
    await tester.pump();
    expect(camera(tester).center.latitude, 44.84);
    expect(camera(tester).center.longitude, -0.58);
  });

  testWidgets('the map takes a new zoom at the same place', (tester) async {
    const place = (latitude: 48.86, longitude: 2.35);
    await tester.pumpWidget(map(place));
    await tester.pumpWidget(map(place, zoom: 6));
    await tester.pump();
    expect(camera(tester).zoom, 6);
    expect(camera(tester).center.latitude, 48.86);
  });
}
