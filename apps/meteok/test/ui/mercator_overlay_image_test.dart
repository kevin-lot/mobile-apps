import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/layer_state.dart';
import 'package:meteok/src/ui/mercator_overlay_image.dart';
import 'package:meteok/src/ui/rain_colors.dart';
import 'package:shared_testing/support/image_bytes.dart';
import 'package:shared_testing/support/real_time_tester.dart';
import 'package:shared_testing/support/test_phone.dart';

/// The image has a line of rain at this latitude.
const _line = 45.0;

/// 10 degrees of latitude, with 100 pixels for each one.
final _bounds = LatLngBounds(
  const LatLng(40, -5),
  const LatLng(50, 5),
);

void main() {
  late ui.FragmentProgram program;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    program = await loadRainProgram();
  });

  /// The rows between the line of rain on the map and its place, with the layer of [overlay].
  Future<double> shift(
    WidgetTester tester,
    BaseOverlayImage Function(ImageProvider) overlay,
  ) async {
    phone.size = const Size(2400, 1800);
    final provider = await tester.inRealTime(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawRect(
        const Rect.fromLTRB(0, 498, 1000, 502),
        // The weakest rain of AROME.
        Paint()..color = const Color(0xFF4B0097),
      );
      final image = await recorder.endRecording().toImage(1000, 1000);
      final png = await image.readBytes(format: .png);
      return MemoryImage(png.buffer.asUint8List());
    });
    const key = ValueKey('map');
    await tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: RepaintBoundary(
          key: key,
          child: FlutterMap(
            options: const MapOptions(
              backgroundColor: Color(0xFFFFFFFF),
              backgroundGridOptions: null,
              initialCenter: LatLng(45.5, 0),
              initialZoom: 6,
            ),
            children: [
              OverlayImageLayer(overlayImages: [overlay(provider)]),
            ],
          ),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    final map = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    final (width, pixels) = await tester.inRealTime(() async {
      final image = await map.toImage();
      return (image.width, await image.readBytes());
    });
    // The middle of the line, weighted: it is not on a full pixel.
    var sum = 0.0;
    var weights = 0.0;
    for (var y = 0; y < map.size.height; y++) {
      final red = pixels.getUint8((y * width + width ~/ 2) * 4);
      sum += (y + 0.5) * (255 - red);
      weights += 255 - red;
    }
    final camera = MapCamera.of(tester.element(find.byType(OverlayImageLayer)));
    final place = camera.projectAtZoom(const LatLng(_line, 0));
    return sum / weights - (place - camera.pixelOrigin).dy;
  }

  testWidgets(
    'a latitude of the image is at its place on the map',
    (
      tester,
    ) async {
      final rows = await shift(
        tester,
        (image) => MercatorOverlayImage(
          bounds: _bounds,
          imageProvider: image,
          program: program,
        ),
      );
      expect(rows, closeTo(0, 0.5));
    },
  );

  testWidgets(
    'the class of flutter_map moves it: ours is necessary',
    (
      tester,
    ) async {
      final rows = await shift(
        tester,
        (image) => OverlayImage(bounds: _bounds, imageProvider: image),
      );
      expect(rows.abs(), greaterThan(2));
    },
  );

  testWidgets(
    'it tells when its image is there, or not',
    (tester) async {
      final told = <LayerState>[];
      MercatorOverlayImage overlay(
        LatLngBounds bounds,
        ImageProvider image,
      ) {
        return MercatorOverlayImage(
          bounds: bounds,
          imageProvider: image,
          onState: told.add,
          program: program,
        );
      }

      await shift(
        tester,
        (image) => overlay(_bounds, image),
      );
      expect(
        told,
        [LayerState.loads, LayerState.ready],
      );

      // The old image of the same place is still right.
      await shift(
        tester,
        (_) => overlay(_bounds, MemoryImage(Uint8List(3))),
      );
      expect(
        told,
        [LayerState.loads, LayerState.ready],
      );

      // At another place, the rest of the map would look dry.
      final other = LatLngBounds(
        const LatLng(41, -5),
        const LatLng(51, 5),
      );
      await shift(
        tester,
        (_) => overlay(other, MemoryImage(Uint8List(4))),
      );
      expect(
        told.skip(2),
        [LayerState.loads, LayerState.failed],
      );
    },
  );
}
