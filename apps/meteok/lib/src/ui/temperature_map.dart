/// The maps of the temperature: the grid of a model, in the colors of the app,
/// on the base map.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../place.dart';
import '../providers.dart';
import '../rain/arome.dart';
import '../temperature/grib.dart';
import '../temperature/temperature_client.dart';
import 'base_map.dart';
import 'rain_map.dart';
import 'temperature_colors.dart';

const _opacity = 0.65;

/// The image of a grid, with the edges of its cells.
typedef _Shown = ({LatLngBounds bounds, ui.Image image});

/// The image of [grid], each row at its place on a map in Mercator: the rows
/// of the image are at equal distances on the map, not in degrees.
Future<ui.Image> temperatureImage(TemperatureGrid grid) {
  final half = grid.step / 2;
  final top = _mercator(grid.north + half);
  final bottom = _mercator(grid.south - half);
  final width = grid.columns;
  final height = grid.rows;
  final pixels = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    final latitude = _latitude(top + (bottom - top) * (y + 0.5) / height);
    final row = ((grid.north - latitude) / grid.step).round().clamp(
      0,
      height - 1,
    );
    for (var x = 0; x < width; x++) {
      final celsius = grid.celsius[row * width + x];
      // No value: transparent.
      if (celsius.isNaN) continue;
      final color = temperatureColor(celsius);
      final at = (y * width + x) * 4;
      pixels
        ..[at] = (color.r * 255).round()
        ..[at + 1] = (color.g * 255).round()
        ..[at + 2] = (color.b * 255).round()
        ..[at + 3] = 255;
    }
  }
  final image = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    pixels,
    width,
    height,
    ui.PixelFormat.rgba8888,
    image.complete,
  );
  return image.future;
}

double _latitude(double mercator) =>
    (2 * math.atan(math.exp(mercator)) - math.pi / 2) * 180 / math.pi;

double _mercator(double latitude) =>
    math.log(math.tan(math.pi / 4 + latitude * math.pi / 360));

/// The temperatures of [model] at [time], on the part of the map that shows.
/// Nothing while they load; a sentence when they fail.
class TemperatureLayer extends ConsumerStatefulWidget {
  const TemperatureLayer({super.key, required this.model, required this.time});

  final TemperatureModel model;

  final DateTime time;

  @override
  ConsumerState<TemperatureLayer> createState() => _TemperatureLayerState();
}

/// The temperatures of [model] at [time] around [place]: the place is in the
/// middle. The finger does not move the map.
class TemperatureMap extends StatefulWidget {
  const TemperatureMap({
    super.key,
    required this.icon,
    required this.label,
    required this.model,
    required this.place,
    required this.time,
    required this.timeText,
    required this.zoom,
  });

  /// Beside the time on the map.
  final IconData icon;

  /// What a screen reader says of the map.
  final String label;

  final TemperatureModel model;

  final Place place;

  final DateTime time;

  final String timeText;

  final double zoom;

  /// To about 1 km: the noise of the position does not move the map.
  LatLng get center => LatLng(
    (place.latitude * 100).round() / 100,
    (place.longitude * 100).round() / 100,
  );

  @override
  State<TemperatureMap> createState() => _TemperatureMapState();
}

class _TemperatureMapState extends State<TemperatureMap> {
  final _map = MapController();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    children: [
      Expanded(
        child: Semantics(
          image: true,
          label: widget.label,
          child: ExcludeSemantics(
            child: ClipRRect(
              borderRadius: .circular(12),
              child: Stack(
                fit: .expand,
                children: [
                  FlutterMap(
                    mapController: _map,
                    options: MapOptions(
                      backgroundGridOptions: null,
                      initialCenter: widget.center,
                      initialZoom: widget.zoom,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.none,
                      ),
                    ),
                    children: [
                      const BaseMapLayer(),
                      TemperatureLayer(model: widget.model, time: widget.time),
                    ],
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: MapTime(icon: widget.icon, text: widget.timeText),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      const TemperatureScale(),
    ],
  );

  @override
  void didUpdateWidget(TemperatureMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.center == oldWidget.center) return;
    // The layers follow the map, and it cannot move in a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _map.move(widget.center, widget.zoom);
    });
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }
}

/// The colors of the maps and their degrees, under each map.
class TemperatureScale extends StatelessWidget {
  const TemperatureScale({super.key});

  static const height = 6.0;

  @override
  Widget build(BuildContext context) {
    final style = TextTheme.of(context).labelSmall
        ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant);
    return ExcludeSemantics(
      child: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: .circular(height / 2),
              gradient: LinearGradient(
                colors: [for (final (_, color) in temperatureStops) color],
              ),
            ),
            child: const SizedBox(height: height, width: double.infinity),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              for (final (degrees, _) in temperatureStops)
                Text('${degrees.round()}°', style: style),
            ],
          ),
        ],
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter(this.shown, this.camera);

  final MapCamera camera;

  final _Shown shown;

  @override
  void paint(Canvas canvas, Size size) {
    final (:bounds, :image) = shown;
    final rect = Rect.fromPoints(
      camera.getOffsetFromOrigin(bounds.northWest),
      camera.getOffsetFromOrigin(bounds.southEast),
    );
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      rect,
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: _opacity)
        ..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.shown != shown || old.camera != camera;
}

class _TemperatureLayerState extends ConsumerState<TemperatureLayer> {
  /// The grid on the map: an old one stays until the new one is drawn.
  TemperatureGrid? _grid;

  _Shown? _shown;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final zone = aromeZone(camera.visibleBounds);
    if (zone == null) return const SizedBox.shrink();
    final request = temperatureGridProvider((
      model: widget.model,
      time: widget.time,
      zone: (
        east: zone.east,
        north: zone.north,
        south: zone.south,
        west: zone.west,
      ),
    ));
    final grid = ref.watch(request);
    // Each reading of the forecast reads the key again: a failed grid then
    // tries again.
    ref.listen(portalKeyRefusedProvider, (old, next) {
      final isFirst = old == null || !old.hasValue && !old.hasError;
      if (!isFirst && !next.isLoading && ref.read(request).hasError) {
        ref.invalidate(request);
      }
    });
    if (grid.error case final error?) {
      debugPrint('No temperature map: $error');
    }
    if (grid.value case final value? when !identical(value, _grid)) {
      _grid = value;
      unawaited(_draw(value));
    }
    final shown = _shown;
    return Stack(
      fit: .expand,
      children: [
        if (shown != null) CustomPaint(painter: _GridPainter(shown, camera)),
        if (grid.hasError && shown == null)
          Positioned(
            bottom: 8,
            left: 8,
            right: 8,
            child: MapTime(
              icon: Icons.cloud_off,
              text: 'The temperature is not available now.',
            ),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _shown?.image.dispose();
    super.dispose();
  }

  Future<void> _draw(TemperatureGrid grid) async {
    final image = await temperatureImage(grid);
    if (!mounted || !identical(grid, _grid)) return image.dispose();
    final half = grid.step / 2;
    final old = _shown;
    setState(() {
      _shown = (
        bounds: LatLngBounds(
          LatLng(grid.south - half, grid.west - half),
          LatLng(grid.north + half, grid.east + half),
        ),
        image: image,
      );
    });
    old?.image.dispose();
  }
}
