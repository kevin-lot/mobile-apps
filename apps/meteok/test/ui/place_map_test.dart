import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_vector_tiles/flutter_map_vector_tiles.dart' as vt;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/place.dart';
import 'package:meteok/src/providers.dart';
import 'package:meteok/src/slow_loading.dart';
import 'package:meteok/src/ui/base_map.dart';
import 'package:meteok/src/ui/layer_state.dart';
import 'package:meteok/src/ui/place_map.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:meteok/src/ui/view_skeleton.dart';
import 'package:shared_storage/settings.dart';

import '../places.dart';

void main() {
  Widget map(
    Place place, {
    Future<vt.Style?> Function()? base,
    LayerState state = .ready,
    double zoom = 9,
  }) {
    return ProviderScope(
      overrides: [
        baseMapStyleProvider.overrideWith((ref) => base?.call() ?? Future.value()),
        slowLoadingProvider.overrideWith(() => SlowLoading(MemorySettings())),
      ],
      child: MaterialApp(
        home: PlaceMap(
          label: 'A map',
          layers: const [SizedBox()],
          place: place,
          state: state,
          under: const Text('Under'),
          zoom: zoom,
        ),
        localizationsDelegates: meteokTextsDelegates,
      ),
    );
  }

  final paris = placeAt(latitude: 48.86, longitude: 2.35);

  MapCamera camera(WidgetTester tester) {
    return MapCamera.of(tester.element(find.byType(BaseMapLayer)));
  }

  testWidgets(
    'the place is in the middle, to about 1 km',
    (tester) async {
      await tester.pumpWidget(
        map(
          placeAt(
            latitude: 44.8378,
            longitude: -0.5792,
          ),
        ),
      );
      expect(camera(tester).center.latitude, 44.84);
      expect(camera(tester).center.longitude, -0.58);
      expect(camera(tester).zoom, 9);
      expect(find.text('Under'), findsOneWidget);
      expect(
        find.bySemanticsLabel('A map'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'the map moves with a new place, not with its noise',
    (
      tester,
    ) async {
      await tester.pumpWidget(map(paris));
      await tester.pumpWidget(
        map(
          placeAt(
            latitude: 48.861,
            longitude: 2.351,
          ),
        ),
      );
      await tester.pump();
      expect(camera(tester).center.latitude, 48.86);
      await tester.pumpWidget(
        map(
          placeAt(
            latitude: 44.84,
            longitude: -0.58,
          ),
        ),
      );
      await tester.pump();
      expect(camera(tester).center.latitude, 44.84);
      expect(camera(tester).center.longitude, -0.58);
    },
  );

  testWidgets(
    'the map takes a new zoom at the same place',
    (tester) async {
      final place = paris;
      await tester.pumpWidget(map(place));
      await tester.pumpWidget(map(place, zoom: 6));
      await tester.pump();
      expect(camera(tester).zoom, 6);
      expect(camera(tester).center.latitude, 48.86);
    },
  );

  testWidgets(
    'the loader covers the map until its layers are ready',
    (
      tester,
    ) async {
      await tester.pumpWidget(map(paris, state: .loads));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(MapSkeleton), findsOneWidget);
      // The layers load under it.
      expect(
        find.byType(BaseMapLayer),
        findsOneWidget,
      );
      await tester.pumpWidget(map(paris));
      await tester.pumpAndSettle();
      expect(find.byType(MapSkeleton), findsNothing);
      // Then it stays away: new data replaces the old one on the map.
      await tester.pumpWidget(map(paris, state: .loads));
      await tester.pumpAndSettle();
      expect(find.byType(MapSkeleton), findsNothing);
    },
  );

  testWidgets(
    'the loader waits for the style of the base too',
    (tester) async {
      final style = Completer<vt.Style?>();
      await tester.pumpWidget(map(paris, base: () => style.future));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(MapSkeleton), findsOneWidget);
      style.complete();
      await tester.pumpAndSettle();
      expect(find.byType(MapSkeleton), findsNothing);
    },
  );

  testWidgets(
    'a base that failed does not hold the layers',
    (tester) async {
      await tester.pumpWidget(
        map(
          paris,
          base: () => Future.error(Exception('No style')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MapSkeleton), findsNothing);
    },
  );
}
