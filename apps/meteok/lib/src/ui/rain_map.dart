/// The maps under the graphs: the rain around the place.
library;

import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/motion.dart';

import '../place.dart';
import '../providers.dart';
import '../rain/arome.dart';
import '../rain/rainbow_client.dart';
import 'arome_layer.dart';
import 'color_scale.dart';
import 'place_map.dart';
import 'rain_colors.dart';
import 'rain_view.dart';
import 'rain_words.dart';

/// The [layer] of the rain at one time. It is [ready] with all its images: a
/// part without its image would look like dry weather.
extension type const RainFrame._(
  ({Widget layer, bool ready, DateTime time}) _value,
) {
  const RainFrame({
    required Widget layer,
    required bool ready,
    required DateTime time,
  }) : this._((layer: layer, ready: ready, time: time));

  Widget get layer => _value.layer;

  bool get ready => _value.ready;

  DateTime get time => _value.time;
}

/// The [frames] of a source. It [failed] when no image came.
extension type const _MapFrames._(
  ({bool failed, List<RainFrame> frames}) _value,
) {
  const _MapFrames({required bool failed, required List<RainFrame> frames})
    : this._((failed: failed, frames: frames));

  bool get failed => _value.failed;

  List<RainFrame> get frames => _value.frames;
}

/// The time of the step on a map, at its top left.
class MapTime extends StatelessWidget {
  const MapTime({super.key, required this.icon, required this.text});

  static const left = 8.0;

  /// Under the lines of the rain, on each map: with or without the lines.
  static const top = 8.0 + RainProgress.height + 6;

  final IconData icon;

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: cardRadius,
        color: colors.surface.withValues(alpha: 0.85),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 8, vertical: 2),
        child: Row(
          mainAxisSize: .min,
          children: [
            Icon(icon, color: colors.onSurface, size: 16),
            const SizedBox(width: 4),
            Flexible(
              child: Text(text, style: TextTheme.of(context).labelLarge),
            ),
          ],
        ),
      ),
    );
  }
}

/// The rain of [frames] on the map, one after the other, in a loop, with a
/// line for each one. Without animations, the one in the middle only: now.
class RainFrames extends StatefulWidget {
  const RainFrames({super.key, required this.frames, required this.view});

  /// The time of one frame on the screen.
  static const stepTime = Duration(seconds: 1);

  final List<RainFrame> frames;

  /// It gives the icon and the words of the time.
  final RainView view;

  @override
  State<RainFrames> createState() => _RainFramesState();
}

/// The map of the rain of [view] around [place], in its middle. The finger
/// does not move it: the place comes from the phone, or from the saved ones.
class RainMap extends ConsumerStatefulWidget {
  const RainMap({
    super.key,
    required this.place,
    required this.view,
    this.refresh = noRefresh,
  });

  final Place place;

  final HandRefresh refresh;

  final RainView view;

  @override
  ConsumerState<RainMap> createState() => _RainMapState();
}

/// The time that goes on: a line for each of the [count] frames, full to the
/// one on the screen. The line in the middle is now: it has its own color.
class RainProgress extends StatelessWidget {
  const RainProgress({super.key, required this.count, required this.shown});

  static const height = 5.0;

  /// The color of now, not the one of the lines. The track keeps it apart from
  /// the rain.
  static const nowColor = Color(0xFFFFB300);

  final int count;

  /// The frame on the screen, from 0.
  final int shown;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    // The base map is light in the two themes: the lines are dark on it.
    final (full, surface) = switch (colors.brightness) {
      Brightness.dark => (colors.primary, colors.surface),
      Brightness.light => (colors.inversePrimary, colors.inverseSurface),
    };
    final track = surface.withValues(alpha: 0.85);
    return Row(
      spacing: 4,
      children: [
        for (var i = 0; i < count; i++)
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                // It shows on the rain, the sea and the roads.
                border: .all(color: track),
                borderRadius: .circular(height / 2),
                color: _color(i, full: full, track: track),
              ),
              child: const SizedBox(height: height),
            ),
          ),
      ],
    );
  }

  Color _color(int line, {required Color full, required Color track}) {
    final isNow = line == count ~/ 2;
    if (line <= shown) return isNow ? nowColor : full;
    // Now stays easy to find before its step.
    return isNow
        ? Color.alphaBlend(nowColor.withValues(alpha: 0.45), track)
        : track;
  }
}

/// The colors of the rain on the maps and their mm/h, under each map.
class RainScale extends StatelessWidget {
  const RainScale({super.key});

  @override
  Widget build(BuildContext context) {
    // The first color, the last one, and one in two between.
    final rates = [
      for (final (i, RainColor(:dbz)) in rainPalette.indexed)
        if (i.isEven) rateText(rainRate(dbz)),
    ];
    return ColorScale(
      colors: [for (final RainColor(:color) in rainPalette) color],
      labels: [...rates.take(rates.length - 1), '${rates.last} mm/h'],
    );
  }
}

class _RainFramesState extends State<RainFrames> {
  static const _margin = 8.0;

  late final AppLifecycleListener _lifecycle;

  /// The step of the loop. The map shows the first one from it with an image.
  var _step = 0;

  /// A timer, not a ticker: one build for each step, not for each frame.
  Timer? _timer;

  bool get _isReady => widget.frames.any((frame) => frame.ready);

  int get _shown {
    final frames = widget.frames;
    var shown = _step % frames.length;
    // The image is late, or missing: the loop goes over its step.
    for (var i = 0; i < frames.length && !frames[shown].ready; i++) {
      shown = (shown + 1) % frames.length;
    }
    return shown;
  }

  @override
  Widget build(BuildContext context) {
    final frames = widget.frames;
    final shown = _shown;
    return Stack(
      fit: .expand,
      children: [
        IndexedStack(
          // The layers that are not on the screen load their images.
          index: _isReady ? shown : null,
          sizing: .expand,
          children: [
            for (final RainFrame(:layer, ready: _, :time) in frames)
              // A new time does not keep the images of the old one.
              KeyedSubtree(key: ValueKey(time), child: layer),
          ],
        ),
        if (_isReady && frames.length > 1 && !animationsOff(context))
          Positioned(
            left: _margin,
            right: _margin,
            top: _margin,
            child: RainProgress(count: frames.length, shown: shown),
          ),
        if (_isReady)
          Positioned(
            left: MapTime.left,
            top: MapTime.top,
            child: MapTime(
              icon: widget.view.icon,
              text: widget.view.timeText(frames[shown].time),
            ),
          ),
      ],
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void dispose() {
    _stop();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _stop, onShow: _follow);
  }

  void _follow() {
    if (animationsOff(context)) {
      _stop();
      // A build follows a change of the setting.
      _step = widget.frames.length ~/ 2;
      return;
    }
    // Off under another screen, as a ticker.
    if (!TickerMode.valuesOf(context).enabled) return _stop();
    _timer ??= Timer.periodic(
      RainFrames.stepTime,
      (_) => setState(() => _step = _isReady ? _shown + 1 : 0),
    );
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }
}

class _RainMapState extends ConsumerState<RainMap> {
  static const _opacity = 0.8;

  /// The images of AROME that loaded for the place, by the time of their step.
  /// False after an error.
  final _images = <DateTime, bool>{};

  /// The number of readings of the forecast: the layers then ask again for the
  /// images that failed, or that are too old.
  var _readings = 0;

  /// The tiles of Rainbow, by the time of their step.
  final _tiles = <DateTime, _RainTiles>{};

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final isNow = view.period == null;
    final arome = isNow ? null : ref.watch(aromeProvider);
    final refused = !isNow && isPortalKeyRefused(ref);
    // The layers of AROME are gone: the next ones start again.
    if (!isNow && (arome == null || refused)) _images.clear();
    final steps = view.steps(ref.watch(clockProvider)());
    final _MapFrames(:failed, :frames) = switch (isNow) {
      true => _rainbow(steps),
      false when arome != null && !refused => _arome(arome, steps),
      false => _MapFrames(failed: false, frames: const <RainFrame>[]),
    };
    // Rainbow has no frame while the first data load.
    final snapshot = isNow ? ref.watch(snapshotProvider) : null;
    final loading =
        snapshot != null &&
        ref.watch(rainbowKeyProvider) != null &&
        !snapshot.hasValue &&
        !snapshot.hasError;
    final style = TextTheme.of(context).bodyMedium
        ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant);
    return PlaceMap(
      failed: failed,
      label: view.mapLabel,
      layers: [if (frames.isNotEmpty) RainFrames(frames: frames, view: view)],
      place: widget.place,
      ready: frames.isEmpty
          ? !loading
          : failed || frames.any((frame) => frame.ready),
      refresh: widget.refresh,
      // Without a word, a map with no rain looks like dry weather. The card
      // of the key is at the top of the screen.
      under: failed || !isNow && (arome == null || refused)
          ? Text('The rain on the map is not available now.', style: style)
          : const RainScale(),
      zoom: view.zoom,
    );
  }

  /// The images of AROME, a layer for each of [steps].
  _MapFrames _arome(AromeClient client, List<DateTime> steps) {
    // The key is read again with the forecast.
    listenPortalKey(ref, () => setState(() => _readings++));
    _images.removeWhere((time, _) => !steps.contains(time));
    return _MapFrames(
      failed: steps.every((time) => _images[time] == false),
      frames: [
        for (final time in steps)
          RainFrame(
            layer: AromeLayer(
              cache: ref.watch(tileCacheProvider),
              client: client,
              onError: () => setState(() => _images[time] = false),
              onLoaded: () => setState(() => _images[time] = true),
              onLoads: () => setState(() => _images.remove(time)),
              opacity: _opacity,
              program: ref.watch(rainProgramProvider),
              reading: _readings,
              time: time,
            ),
            ready: _images[time] ?? false,
            time: time,
          ),
      ],
    );
  }

  /// The tiles of Rainbow, a layer for each of [steps].
  _MapFrames _rainbow(List<DateTime> next) {
    ref.listen(snapshotProvider, (_, next) {
      if (next.hasValue && !next.isLoading) setState(() => _readings++);
    });
    final key = ref.watch(rainbowKeyProvider);
    final reading = ref.watch(snapshotProvider);
    final snapshot = reading.value;
    // New steps wait for the new data: the old data would cost more requests.
    final steps = reading.isLoading ? _tiles.keys.toList() : next;
    if (steps.isEmpty) return _MapFrames(failed: false, frames: const []);
    if (key == null || snapshot == null) {
      return _MapFrames(failed: false, frames: const []);
    }
    _tiles.removeWhere((time, _) => !steps.contains(time));
    _RainTiles tilesOf(DateTime time) => _tiles[time] ??= _RainTiles(
      cachingProvider: ref.watch(tileCacheProvider),
      httpClient: ref.watch(rainTileClientProvider),
      onChange: () {
        if (mounted) setState(() {});
      },
    );
    for (final time in steps) {
      tilesOf(time).headers[rainbowKeyHeader] = key.value;
    }
    return _MapFrames(
      failed: steps.every((time) => tilesOf(time).isFailed),
      frames: [
        for (final time in steps)
          RainFrame(
            layer: TileLayer(
              // Another value loads the tiles again, and keeps the old ones.
              additionalOptions: {'reading': '$_readings'},
              maxNativeZoom: rainbowZoom,
              panBuffer: 0,
              tileBuilder: _rainTile,
              tileDisplay: const TileDisplay.instantaneous(),
              tileProvider: tilesOf(time),
              urlTemplate: rainbowTiles(time, snapshot: snapshot),
              userAgentPackageName: 'me.kevinlot.meteok',
            ),
            ready: tilesOf(time).isReady,
            time: time,
          ),
      ],
    );
  }

  /// A tile of Rainbow in the colors of the app, with no rain while it loads.
  Widget _rainTile(BuildContext context, Widget _, TileImage tile) =>
      switch (tile.imageInfo?.image) {
        null => const SizedBox.shrink(),
        final image => CustomPaint(
          painter: RainPainter(
            format: const RainbowFormat(),
            image: image,
            opacity: _opacity,
            program: ref.read(rainProgramProvider),
          ),
        ),
      };
}

/// The tiles of the rain at one time. flutter_map does not tell when a layer has
/// all its tiles: this provider does, with [onChange].
class _RainTiles extends NetworkTileProvider {
  _RainTiles({
    required super.cachingProvider,
    required super.httpClient,
    required this.onChange,
  }) : super(attemptDecodeOfHttpErrorResponses: false, headers: {});

  /// The tiles on the map, with the last image that the layer asked for.
  final _asked = <TileCoordinates, ImageProvider>{};

  final _failed = <TileCoordinates>{};

  /// A tile stays here when its new image fails: the old one is on the map.
  final _loaded = <TileCoordinates>{};

  /// Never called in a build.
  final VoidCallback onChange;

  /// A tile is missing, with no old image.
  bool get isFailed => !isReady && _failed.isNotEmpty;

  bool get isReady => _asked.isNotEmpty && _loaded.containsAll(_asked.keys);

  @override
  ImageProvider getImageWithCancelLoadingSupport(
    TileCoordinates coordinates,
    TileLayer options,
    Future<void> cancelLoading,
  ) {
    final image = super.getImageWithCancelLoadingSupport(
      coordinates,
      options,
      cancelLoading,
    );
    _asked[coordinates] = image;
    _failed.remove(coordinates);
    unawaited(cancelLoading.then((_) => _forget(coordinates, image)));
    // The layer gets the same stream: the tile is not loaded two times.
    final stream = image.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    void end(Set<TileCoordinates> tiles) {
      stream.removeListener(listener);
      // The layer asked for another image since, or the tile left the map.
      if (!identical(_asked[coordinates], image)) return;
      tiles.add(coordinates);
      onChange();
    }

    listener = ImageStreamListener((image, _) {
      image.dispose();
      // The image can be there already, in the build of the layer.
      scheduleMicrotask(() => end(_loaded));
    }, onError: (_, _) => scheduleMicrotask(() => end(_failed)));
    stream.addListener(listener);
    return image;
  }

  /// The tile left the map: the step does not wait for it.
  void _forget(TileCoordinates coordinates, ImageProvider image) {
    if (!identical(_asked[coordinates], image)) return;
    _asked.remove(coordinates);
    _failed.remove(coordinates);
    _loaded.remove(coordinates);
    onChange();
  }
}
