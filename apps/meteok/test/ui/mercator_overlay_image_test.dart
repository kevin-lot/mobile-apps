import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/mercator_overlay_image.dart';

/// The image has a red line at this latitude.
const _line = 45.0;

/// 10 degrees of latitude, with 100 pixels for each one.
final _bounds = LatLngBounds(const LatLng(40, -5), const LatLng(50, 5));

void main() {
  /// The row of the red line on the map, with the layer of [overlay].
  Future<({double drawn, double expected})> line(
    WidgetTester tester,
    BaseOverlayImage Function(ImageProvider) overlay,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final provider = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawRect(
        const Rect.fromLTRB(0, 498, 1000, 502),
        Paint()..color = const Color(0xFFFF0000),
      );
      final image = await recorder.endRecording().toImage(1000, 1000);
      final png = await image.toByteData(format: .png);
      return MemoryImage(png!.buffer.asUint8List());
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
              OverlayImageLayer(overlayImages: [overlay(provider!)]),
            ],
          ),
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    final map = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    final (width, pixels) = (await tester.runAsync(() async {
      final image = await map.toImage();
      return (image.width, (await image.toByteData())!);
    }))!;
    // The middle of the red, weighted: a line is not on a full pixel.
    var sum = 0.0;
    var weights = 0.0;
    for (var y = 0; y < map.size.height; y++) {
      final green = pixels.getUint8((y * width + width ~/ 2) * 4 + 1);
      sum += (y + 0.5) * (255 - green);
      weights += 255 - green;
    }
    final camera = MapCamera.of(tester.element(find.byType(OverlayImageLayer)));
    return (
      drawn: sum / weights,
      expected:
          (camera.projectAtZoom(const LatLng(_line, 0)) - camera.pixelOrigin)
              .dy,
    );
  }

  testWidgets('a latitude of the image is at its place on the map', (
    tester,
  ) async {
    final (:drawn, :expected) = await line(
      tester,
      (image) => MercatorOverlayImage(bounds: _bounds, imageProvider: image),
    );
    expect(drawn, closeTo(expected, 0.5));
  });

  testWidgets('the class of flutter_map moves it: ours is necessary', (
    tester,
  ) async {
    final (:drawn, :expected) = await line(
      tester,
      (image) => OverlayImage(bounds: _bounds, imageProvider: image),
    );
    expect((drawn - expected).abs(), greaterThan(2));
  });

  testWidgets('it tells when its image is there, or not', (tester) async {
    final told = <String>[];
    MercatorOverlayImage overlay(LatLngBounds bounds, ImageProvider image) =>
        MercatorOverlayImage(
          bounds: bounds,
          imageProvider: image,
          onError: () => told.add('error'),
          onLoaded: () => told.add('loaded'),
        );
    await line(tester, (image) => overlay(_bounds, image));
    expect(told, ['loaded']);

    // The old image of the same place is still right.
    await line(tester, (_) => overlay(_bounds, MemoryImage(Uint8List(3))));
    expect(told, ['loaded']);

    // At another place, the rest of the map would look dry.
    final other = LatLngBounds(const LatLng(41, -5), const LatLng(51, 5));
    await line(tester, (_) => overlay(other, MemoryImage(Uint8List(4))));
    expect(told, ['loaded', 'error']);
  });
}
