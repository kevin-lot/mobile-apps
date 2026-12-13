/// The maps under the graphs: the rain around the place.
library;

import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/motion.dart';

import '../place.dart';
import '../providers.dart';
import '../rain/arome.dart';
import '../rain/rainbow_client.dart';
import 'arome_layer.dart';
import 'rain_colors.dart';
import 'rain_view.dart';
import 'settings_screen.dart';

/// The tiles of Plan IGN, for the whole of France, with no key.
const _planIgn =
    'https://data.geopf.fr/wmts?SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0'
    '&LAYER=GEOGRAPHICALGRIDSYSTEMS.PLANIGNV2&STYLE=normal&FORMAT=image/png'
    '&TILEMATRIXSET=PM&TILEMATRIX={z}&TILEROW={y}&TILECOL={x}';

/// The [layer] of the rain at one time. It is [ready] with all its images: a
/// part without its image would look like dry weather.
typedef RainFrame = ({Widget layer, bool ready, DateTime time});

double _rounded(double degrees) => (degrees * 100).round() / 100;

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

/// The map of the rain around [place], in its middle. The finger does not
/// move it: the place is where the phone is.
class RainMap extends StatefulWidget {
  const RainMap({super.key, required this.place, required this.view});

  static const height = 280.0;

  final Place place;

  final RainView view;

  @override
  State<RainMap> createState() => _RainMapState();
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
            for (final (:layer, ready: _, :time) in frames)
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
            left: _margin,
            // At the same place on each map, with or without the lines.
            top: _margin + RainProgress.height + 6,
            child: _StepTime(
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

class _RainMapState extends State<RainMap> {
  /// The views that the user opened. Their maps stay: one that comes back
  /// shows its tiles at once, and not the base then the rain.
  final _opened = <RainView>{};

  @override
  Widget build(BuildContext context) {
    _opened.add(widget.view);
    return Column(
      children: [
        for (final view in RainView.values)
          if (_opened.contains(view))
            Offstage(
              key: ValueKey(view),
              offstage: view != widget.view,
              child: TickerMode(
                enabled: view == widget.view,
                child: _ViewMap(
                  // To about 1 km: the noise of the position does not move
                  // the map.
                  center: LatLng(
                    _rounded(widget.place.latitude),
                    _rounded(widget.place.longitude),
                  ),
                  view: view,
                ),
              ),
            ),
      ],
    );
  }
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

/// The time of the step on the map.
class _StepTime extends StatelessWidget {
  const _StepTime({required this.icon, required this.text});

  final IconData icon;

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: .circular(12),
        color: colors.surface.withValues(alpha: 0.85),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 8, vertical: 2),
        child: Row(
          mainAxisSize: .min,
          children: [
            Icon(icon, color: colors.onSurface, size: 16),
            const SizedBox(width: 4),
            Text(text, style: TextTheme.of(context).labelLarge),
          ],
        ),
      ),
    );
  }
}

/// The map of a [view].
class _ViewMap extends ConsumerStatefulWidget {
  const _ViewMap({required this.center, required this.view});

  final LatLng center;

  final RainView view;

  @override
  ConsumerState<_ViewMap> createState() => _ViewMapState();
}

class _ViewMapState extends ConsumerState<_ViewMap> {
  static const _opacity = 0.8;

  final _map = MapController();

  /// The images of AROME that loaded, by the time of their step. False after
  /// an error.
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
    // Not value: it keeps the answer for the old key.
    final refused =
        !isNow &&
        switch (ref.watch(portalKeyRefusedProvider)) {
          AsyncData(:final value) => value,
          _ => false,
        };
    // The layers of AROME are gone: the next ones start again.
    if (!isNow && (arome == null || refused)) _images.clear();
    final steps = view.steps(ref.watch(clockProvider)());
    final (:failed, :frames) = switch (isNow) {
      true => _rainbow(steps),
      false when arome != null && !refused => _arome(arome, steps),
      false => (failed: false, frames: const <RainFrame>[]),
    };
    final style = TextTheme.of(context).bodyMedium
        ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant);
    return Column(
      crossAxisAlignment: .start,
      children: [
        Semantics(
          image: true,
          label: view.mapLabel,
          child: ExcludeSemantics(
            child: ClipRRect(
              borderRadius: .circular(12),
              child: SizedBox(
                height: RainMap.height,
                child: FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    backgroundGridOptions: null,
                    initialCenter: widget.center,
                    initialZoom: view.zoom,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      // The finger does not move the map: no tile around it.
                      panBuffer: 0,
                      tileDisplay: const TileDisplay.instantaneous(),
                      tileProvider: ref.watch(mapTilesProvider),
                      urlTemplate: _planIgn,
                      userAgentPackageName: 'me.kevinlot.meteok',
                    ),
                    if (frames.isNotEmpty)
                      RainFrames(frames: frames, view: view),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Without a word, a map with no rain looks like dry weather.
        if (failed) ...[
          const SizedBox(height: 8),
          Text('The rain on the map is not available now.', style: style),
        ],
        if (!isNow && (arome == null || refused)) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  refused
                      ? 'Météo-France refused the API key for AROME. Check it '
                            'in the settings.'
                      : 'Enter the Météo-France API key to see the rain on '
                            'the map.',
                  style: style,
                ),
              ),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).push(SettingsScreen.route()),
                child: const Text('Settings'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  void didUpdateWidget(_ViewMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.center == oldWidget.center) return;
    // The layers follow the map, and it cannot move in a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _map.move(widget.center, widget.view.zoom);
    });
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  /// The images of AROME, a layer for each of [steps].
  ({bool failed, List<RainFrame> frames}) _arome(
    AromeClient client,
    List<DateTime> steps,
  ) {
    // The key is read again with the forecast. Not the first time: the images
    // load then too.
    ref.listen(portalKeyRefusedProvider, (old, next) {
      final isFirst = old == null || !old.hasValue && !old.hasError;
      if (!isFirst && !next.isLoading) setState(() => _readings++);
    });
    _images.removeWhere((time, _) => !steps.contains(time));
    return (
      failed: steps.every((time) => _images[time] == false),
      frames: [
        for (final time in steps)
          (
            layer: AromeLayer(
              cache: ref.watch(tileCacheProvider),
              client: client,
              onError: () => setState(() => _images[time] = false),
              onLoaded: () => setState(() => _images[time] = true),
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
  ({bool failed, List<RainFrame> frames}) _rainbow(List<DateTime> next) {
    ref.listen(snapshotProvider, (_, next) {
      if (next.hasValue && !next.isLoading) setState(() => _readings++);
    });
    final key = ref.watch(rainbowKeyProvider);
    final reading = ref.watch(snapshotProvider);
    final snapshot = reading.value;
    // New steps wait for the new data: the old data would cost more requests.
    final steps = reading.isLoading ? _tiles.keys.toList() : next;
    if (steps.isEmpty) return (failed: false, frames: const []);
    if (key == null || snapshot == null) {
      return (failed: false, frames: const []);
    }
    _tiles.removeWhere((time, _) => !steps.contains(time));
    for (final time in steps) {
      final tiles = _tiles[time] ??= _RainTiles(
        cachingProvider: ref.watch(tileCacheProvider),
        httpClient: ref.watch(rainTileClientProvider),
        onChange: () {
          if (mounted) setState(() {});
        },
      );
      tiles.headers[rainbowKeyHeader] = key.value;
    }
    return (
      failed: steps.every((time) => _tiles[time]!.isFailed),
      frames: [
        for (final time in steps)
          (
            layer: TileLayer(
              // Another value loads the tiles again, and keeps the old ones.
              additionalOptions: {'reading': '$_readings'},
              maxNativeZoom: rainbowZoom,
              panBuffer: 0,
              tileBuilder: _rainTile,
              tileDisplay: const TileDisplay.instantaneous(),
              tileProvider: _tiles[time],
              urlTemplate: rainbowTiles(time, snapshot: snapshot),
              userAgentPackageName: 'me.kevinlot.meteok',
            ),
            ready: _tiles[time]!.isReady,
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
