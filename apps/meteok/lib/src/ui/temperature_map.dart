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
import '../rain/hourly_forecast.dart';
import '../temperature/grib.dart';
import '../temperature/temperature_client.dart';
import 'color_scale.dart';
import 'place_map.dart';
import 'rain_map.dart';
import 'temperature_colors.dart';

/// The image of a grid, with the edges of its cells.
extension type const _Shown._(({LatLngBounds bounds, ui.Image image}) _value) {
  const _Shown({required LatLngBounds bounds, required ui.Image image})
    : this._((bounds: bounds, image: image));

  LatLngBounds get bounds => _value.bounds;

  ui.Image get image => _value.image;
}

const _opacity = 0.65;

/// The temperatures of [model] at [time], on the part of the map that shows.
/// Nothing while they load; a sentence when they fail.
class TemperatureLayer extends ConsumerStatefulWidget {
  const TemperatureLayer({
    super.key,
    required this.model,
    required this.onReads,
    required this.onShown,
    required this.time,
  });

  final TemperatureModel model;

  /// A grid loads: the same one again, or the one of a new place or time.
  /// Never called in a build.
  final VoidCallback onReads;

  /// The grid is drawn, or it failed: the map waits no more. Never
  /// called in a build.
  final void Function({required bool failed}) onShown;

  final DateTime time;

  @override
  ConsumerState<TemperatureLayer> createState() => _TemperatureLayerState();
}

/// The temperatures of [model] at [time] around [place].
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
    this.refresh = noRefresh,
  });

  /// Beside the time on the map.
  final IconData icon;

  /// What a screen reader says of the map.
  final String label;

  final TemperatureModel model;

  final Place place;

  final HandRefresh refresh;

  final DateTime time;

  final String timeText;

  final double zoom;

  @override
  State<TemperatureMap> createState() => _TemperatureMapState();
}

/// The colors of the maps and their degrees, under each map.
class TemperatureScale extends StatelessWidget {
  const TemperatureScale({super.key});

  @override
  Widget build(BuildContext context) => ColorScale(
    colors: [for (final ColorStop(:color) in temperatureStops) color],
    labels: [
      for (final ColorStop(:value) in temperatureStops) '${value.round()}°',
    ],
  );
}

class _GridPainter extends CustomPainter {
  const _GridPainter(this.shown, this.camera);

  final MapCamera camera;

  final _Shown shown;

  @override
  void paint(Canvas canvas, Size size) {
    final _Shown(:bounds, :image) = shown;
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
  /// The map knows that it waits no more.
  var _told = false;

  /// The grid on the map: an old one stays until the new one is drawn, or
  /// failed.
  TemperatureGrid? _grid;

  /// The grid that the map asks for.
  Object? _request;

  _Shown? _shown;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final zone = aromeZone(camera.visibleBounds);
    if (zone == null) {
      _tell(failed: false);
      return const SizedBox.shrink();
    }
    final wanted = TemperatureGridRequest(
      model: widget.model,
      time: widget.time,
      zone: GridZone(
        east: Longitude(zone.east),
        north: Latitude(zone.north),
        south: Latitude(zone.south),
        west: Longitude(zone.west),
      ),
    );
    final request = temperatureGridProvider(wanted);
    final grid = ref.watch(request);
    final isOther = _request != null && _request != request;
    _request = request;
    // The listener below tells only a new reading of the same grid.
    if (isOther && grid.isLoading) _tellReads();
    // Each reading of the forecast reads the key again: a failed grid then
    // tries again.
    listenPortalKey(ref, () {
      if (ref.read(request).hasError) ref.invalidate(request);
    });
    // After the first answer: the map waits for the next one too.
    ref.listen(request, (old, next) {
      if (next.isLoading) return widget.onReads();
      if (next.hasError) widget.onShown(failed: true);
    });
    if (grid.error case final error?) {
      debugPrint('No temperature map: $error');
      _tell(failed: true);
      // Only the last grid of this place and time can stay.
      if (!grid.hasValue) _drop();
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

  /// Takes the old grid off the map. In a build: its last frame still has the
  /// image.
  void _drop() {
    final old = _shown;
    _grid = null;
    _shown = null;
    if (old == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => old.image.dispose());
  }

  Future<void> _draw(TemperatureGrid grid) async {
    final image = await temperatureImage(grid);
    if (!mounted || !identical(grid, _grid)) return image.dispose();
    final half = grid.step / 2;
    final old = _shown;
    setState(() {
      _shown = _Shown(
        bounds: LatLngBounds(
          LatLng(grid.south.value - half, grid.west.value - half),
          LatLng(grid.north.value + half, grid.east.value + half),
        ),
        image: image,
      );
    });
    old?.image.dispose();
    widget.onShown(failed: false);
  }

  /// After the build, once: the map waits no more.
  void _tell({required bool failed}) {
    if (_told) return;
    _told = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShown(failed: failed);
    });
  }

  void _tellReads() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) widget.onReads();
  });
}

class _TemperatureMapState extends State<TemperatureMap> {
  var _failed = false;

  var _ready = false;

  @override
  Widget build(BuildContext context) => PlaceMap(
    failed: _failed,
    label: widget.label,
    layers: [
      TemperatureLayer(
        model: widget.model,
        onReads: () => setState(() => _ready = false),
        onShown: ({required failed}) {
          if (!mounted || _ready && _failed == failed) return;
          setState(() {
            _failed = failed;
            _ready = true;
          });
        },
        time: widget.time,
      ),
    ],
    overlays: [
      Positioned(
        left: MapTime.left,
        top: MapTime.top,
        child: MapTime(icon: widget.icon, text: widget.timeText),
      ),
    ],
    place: widget.place,
    ready: _ready,
    refresh: widget.refresh,
    under: const TemperatureScale(),
    zoom: widget.zoom,
  );
}

/// The image of [grid], each row at its place on a map in Mercator: the rows
/// of the image are at equal distances on the map, not in degrees.
Future<ui.Image> temperatureImage(TemperatureGrid grid) {
  final half = grid.step / 2;
  final top = _mercator(grid.north.value + half);
  final bottom = _mercator(grid.south.value - half);
  final width = grid.columns;
  final height = grid.rows;
  final pixels = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    final latitude = _latitude(top + (bottom - top) * (y + 0.5) / height);
    final row = ((grid.north.value - latitude) / grid.step).round().clamp(
      0,
      height - 1,
    );
    for (var x = 0; x < width; x++) {
      final celsius = grid.celsius[row * width + x];
      // No value: transparent.
      if (celsius.isNaN) continue;
      final color = temperatureColor(Celsius(celsius));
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
