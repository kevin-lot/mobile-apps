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
import '../rain/hourly_forecast.dart';
import '../temperature/grib.dart';
import '../temperature/temperature_client.dart';
import 'arome_layer.dart';
import 'color_scale.dart';
import 'layer_state.dart';
import 'map_frames.dart';
import 'place_map.dart';
import 'rain_view.dart';
import 'temperature_colors.dart';
import 'texts.dart';

/// The image of a grid, with the edges of its cells.
extension type const _Shown._(({LatLngBounds bounds, ui.Image image}) _value) {
  const _Shown({
    required LatLngBounds bounds,
    required ui.Image image,
  }) : this._((bounds: bounds, image: image));

  LatLngBounds get bounds {
    return _value.bounds;
  }

  ui.Image get image {
    return _value.image;
  }
}

const _opacity = 0.65;

/// The temperatures of [model] at [time], on the part of the map that shows.
/// Nothing while they load, or when they fail.
class TemperatureLayer extends StatelessWidget {
  const TemperatureLayer({
    super.key,
    required this.model,
    required this.onState,
    required this.time,
  });

  final TemperatureModel model;

  /// A grid loads, then it is drawn, or it failed with no old one to keep.
  /// Never called in a build.
  final ValueChanged<LayerState> onState;

  final DateTime time;

  @override
  Widget build(BuildContext context) {
    return AromeZoneLayer(
      builder: (context, zone) => _GridLayer(
        onState: onState,
        wanted: TemperatureGridRequest(
          model: model,
          time: time,
          zone: GridZone(
            east: Longitude(zone.east),
            north: Latitude(zone.north),
            south: Latitude(zone.south),
            west: Longitude(zone.west),
          ),
        ),
      ),
      onState: onState,
    );
  }
}

/// The temperatures of [model] at [steps] around [place]: one after the other,
/// from now, or only one.
class TemperatureMap extends StatefulWidget {
  const TemperatureMap({
    super.key,
    required this.model,
    required this.place,
    required this.steps,
    required this.view,
    this.refresh = noRefresh,
  });

  final TemperatureModel model;

  final Place place;

  final HandRefresh refresh;

  /// Always the same number of times for one [view].
  final List<DateTime> steps;

  final RainView view;

  @override
  State<TemperatureMap> createState() {
    return _TemperatureMapState();
  }
}

/// The colors of the maps and their degrees, under each map.
class TemperatureScale extends StatelessWidget {
  const TemperatureScale({super.key});

  @override
  Widget build(BuildContext context) {
    return ColorScale(
      colors: [for (final ColorStop(:color) in temperatureStops) color],
      labels: [
        for (final ColorStop(:value) in temperatureStops) '${value.round()}°',
      ],
    );
  }
}

/// The grid of [wanted] on the map.
class _GridLayer extends ConsumerStatefulWidget {
  const _GridLayer({
    required this.onState,
    required this.wanted,
  });

  /// See [TemperatureLayer.onState].
  final ValueChanged<LayerState> onState;

  final TemperatureGridRequest wanted;

  @override
  ConsumerState<_GridLayer> createState() {
    return _GridLayerState();
  }
}

class _GridLayerState extends ConsumerState<_GridLayer> {
  /// The grid on the map: an old one stays until the new one is drawn, or
  /// failed.
  TemperatureGrid? _grid;

  /// The grid that the map asks for.
  Object? _request;

  _Shown? _shown;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final request = temperatureGridProvider(widget.wanted);
    final grid = ref.watch(request);
    // The listener below tells only the changes of the same grid.
    if (_request != request) {
      if (grid.isLoading) _tell(.loads);
      if (grid.hasError && !grid.isLoading) _tell(.failed);
    }
    _request = request;
    // Each reading of the forecast reads the key again: a failed grid then
    // tries again.
    listenPortalKey(
      ref,
      () {
        if (ref.read(request).hasError) ref.invalidate(request);
      },
    );
    // After the first answer: the map waits for the next one too.
    ref.listen(
      request,
      (old, next) {
        if (next.isLoading) return widget.onState(.loads);
        if (!next.hasError) return;
        // The last grid of this place and time stays on the map.
        widget.onState(next.hasValue && _shown != null ? .ready : .failed);
      },
    );
    if (grid.error case final error?) {
      debugPrint('No temperature map: $error');
      // Only the last grid of this place and time can stay.
      if (!grid.hasValue) _drop();
    }
    if (grid.value case final value? when !identical(value, _grid)) {
      _grid = value;
      unawaited(_draw(value));
    }
    return switch (_shown) {
      final shown? => CustomPaint(
        painter: _GridPainter(shown, camera),
        size: .infinite,
      ),
      null => const SizedBox.shrink(),
    };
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
      _shown = _Shown(
        bounds: LatLngBounds(
          LatLng(
            grid.south.value - half,
            grid.west.value - half,
          ),
          LatLng(
            grid.north.value + half,
            grid.east.value + half,
          ),
        ),
        image: image,
      );
    });
    old?.image.dispose();
    widget.onState(.ready);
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

  /// After the build.
  void _tell(LayerState state) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onState(state);
    });
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter(
    this.shown,
    this.camera,
  );

  final MapCamera camera;

  final _Shown shown;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    final _Shown(:bounds, :image) = shown;
    final rect = Rect.fromPoints(
      camera.getOffsetFromOrigin(bounds.northWest),
      camera.getOffsetFromOrigin(bounds.southEast),
    );
    canvas.drawImageRect(
      image,
      Offset.zero &
          Size(
            image.width.toDouble(),
            image.height.toDouble(),
          ),
      rect,
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: _opacity)
        ..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_GridPainter old) {
    return old.shown != shown || old.camera != camera;
  }
}

class _TemperatureMapState extends State<TemperatureMap> {
  /// The last end of each step, ready or failed: the old grids stay on the map
  /// until the first new one.
  final _ends = <int, LayerState>{};

  /// The state of each step, for the loader of the map.
  final _states = <int, LayerState>{};

  @override
  Widget build(BuildContext context) {
    final steps = widget.steps;
    final view = widget.view;
    // With one new grid, an old one can be of another place: the loop goes
    // over it.
    final shown = _states.containsValue(LayerState.ready) ? _states : _ends;
    return PlaceMap(
      label: view.temperatureMapLabel(context.texts),
      layers: [
        MapFrames(
          frames: [
            // With no key: a step keeps its grid until the one of its new time.
            for (final (i, time) in steps.indexed)
              MapFrame(
                layer: TemperatureLayer(
                  model: widget.model,
                  onState: (state) => _follow(i, state),
                  time: time,
                ),
                state: shown[i] ?? .loads,
                time: time,
              ),
          ],
          now: 0,
          view: view,
        ),
      ],
      overlays: [
        if (LayerState.ofSteps([
              for (var i = 0; i < steps.length; i++) _ends[i] ?? .loads,
            ]) ==
            .failed)
          Positioned(
            bottom: 8,
            left: 8,
            right: 8,
            child: MapTime(
              icon: Icons.cloud_off,
              text: context.texts.temperatureUnavailable,
            ),
          ),
      ],
      place: widget.place,
      refresh: widget.refresh,
      state: .ofSteps([
        for (var i = 0; i < steps.length; i++) _states[i] ?? .loads,
      ]),
      under: const TemperatureScale(),
      zoom: view.zoom,
    );
  }

  void _follow(
    int step,
    LayerState state,
  ) {
    if (!mounted || _states[step] == state) return;
    setState(() {
      _states[step] = state;
      if (state != .loads) _ends[step] = state;
    });
  }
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
    final row = ((grid.north.value - latitude) / grid.step).round().clamp(0, height - 1);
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

double _latitude(double mercator) {
  return (2 * math.atan(math.exp(mercator)) - math.pi / 2) * 180 / math.pi;
}

double _mercator(double latitude) {
  return math.log(math.tan(math.pi / 4 + latitude * math.pi / 360));
}
