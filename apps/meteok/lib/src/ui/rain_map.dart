/// The maps under the graphs: the rain around the place.
library;

import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../place.dart';
import '../providers.dart';
import '../rain/arome.dart';
import '../rain/rainbow_client.dart';
import 'arome_layer.dart';
import 'color_scale.dart';
import 'layer_state.dart';
import 'map_frames.dart';
import 'place_map.dart';
import 'rain_colors.dart';
import 'rain_view.dart';
import 'rain_words.dart';
import 'texts.dart';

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
  ConsumerState<RainMap> createState() {
    return _RainMapState();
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
        if (i.isEven) context.texts.rateText(rainRate(dbz)),
    ];
    return ColorScale(
      colors: [for (final RainColor(:color) in rainPalette) color],
      labels: [...rates.take(rates.length - 1), '${rates.last} mm/h'],
    );
  }
}

class _RainMapState extends ConsumerState<RainMap> {
  static const _opacity = 0.8;

  /// The images of AROME for the place, by the time of their step.
  final _images = <DateTime, LayerState>{};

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
    final frames = switch (isNow) {
      true => _rainbow(steps),
      false when arome != null && !refused => _arome(arome, steps),
      false => const <MapFrame>[],
    };
    // Rainbow has no frame while the first data load.
    final snapshot = isNow ? ref.watch(snapshotProvider) : null;
    final loading =
        snapshot != null && ref.watch(rainbowKeyProvider) != null && !snapshot.hasValue && !snapshot.hasError;
    final state = switch (frames.isEmpty) {
      false => LayerState.ofSteps(frames.map((frame) => frame.state)),
      true => loading ? LayerState.loads : LayerState.ready,
    };
    final style = TextTheme.of(context).bodyMedium?.copyWith(color: ColorScheme.of(context).onSurfaceVariant);
    return PlaceMap(
      label: view.mapLabel(context.texts),
      layers: [
        if (frames.isNotEmpty)
          // Now is in the middle, also of one step.
          MapFrames(
            frames: frames,
            now: frames.length ~/ 2,
            view: view,
          ),
      ],
      place: widget.place,
      refresh: widget.refresh,
      state: state,
      // Without a word, a map with no rain looks like dry weather. The card
      // of the key is at the top of the screen.
      under: state == .failed || !isNow && (arome == null || refused)
          ? Text(
              context.texts.rainMapUnavailable,
              style: style,
            )
          : const RainScale(),
      zoom: view.zoom,
    );
  }

  /// The images of AROME, a layer for each of [steps].
  List<MapFrame> _arome(
    AromeClient client,
    List<DateTime> steps,
  ) {
    // The key is read again with the forecast.
    listenPortalKey(ref, () => setState(() => _readings++));
    _images.removeWhere((time, _) => !steps.contains(time));
    return [
      for (final time in steps)
        MapFrame(
          layer: AromeLayer(
            cache: ref.watch(tileCacheProvider),
            client: client,
            // A new time does not keep the image of the old one.
            key: ValueKey(time),
            onState: (state) => setState(() => _images[time] = state),
            opacity: _opacity,
            program: ref.watch(rainProgramProvider),
            reading: _readings,
            time: time,
          ),
          state: _images[time] ?? .loads,
          time: time,
        ),
    ];
  }

  /// The tiles of Rainbow, a layer for each of [steps].
  List<MapFrame> _rainbow(List<DateTime> next) {
    ref.listen(
      snapshotProvider,
      (_, next) {
        if (next.hasValue && !next.isLoading) setState(() => _readings++);
      },
    );
    final key = ref.watch(rainbowKeyProvider);
    final reading = ref.watch(snapshotProvider);
    final snapshot = reading.value;
    // New steps wait for the new data: the old data would cost more requests.
    final steps = reading.isLoading ? _tiles.keys.toList() : next;
    if (steps.isEmpty || key == null || snapshot == null) return const [];
    _tiles.removeWhere((time, _) => !steps.contains(time));
    _RainTiles tilesOf(DateTime time) {
      return _tiles[time] ??= _RainTiles(
        cachingProvider: ref.watch(tileCacheProvider),
        httpClient: ref.watch(rainTileClientProvider),
        onChange: () {
          if (mounted) setState(() {});
        },
      );
    }

    for (final time in steps) {
      tilesOf(time).headers.addAll(key.headers);
    }
    return [
      for (final time in steps)
        MapFrame(
          layer: TileLayer(
            // Another value loads the tiles again, and keeps the old ones.
            additionalOptions: {'reading': '$_readings'},
            // A new time does not keep the tiles of the old one.
            key: ValueKey(time),
            maxNativeZoom: rainbowZoom,
            panBuffer: 0,
            tileBuilder: _rainTile,
            tileDisplay: const TileDisplay.instantaneous(),
            tileProvider: tilesOf(time),
            urlTemplate: rainbowTiles(time, snapshot: snapshot),
            userAgentPackageName: 'me.kevinlot.meteok',
          ),
          state: tilesOf(time).state,
          time: time,
        ),
    ];
  }

  /// A tile of Rainbow in the colors of the app, with no rain while it loads.
  Widget _rainTile(
    BuildContext context,
    Widget _,
    TileImage tile,
  ) {
    return switch (tile.imageInfo?.image) {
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
}

/// The tiles of the rain at one time. flutter_map does not tell when a layer has
/// all its tiles: this provider does, with [onChange].
class _RainTiles extends NetworkTileProvider {
  _RainTiles({
    required super.cachingProvider,
    required super.httpClient,
    required this.onChange,
  }) : super(
         attemptDecodeOfHttpErrorResponses: false,
         headers: {},
       );

  /// The tiles on the map, with the last image that the layer asked for.
  final _asked = <TileCoordinates, ImageProvider>{};

  final _failed = <TileCoordinates>{};

  /// A tile stays here when its new image fails: the old one is on the map.
  final _loaded = <TileCoordinates>{};

  /// Never called in a build.
  final VoidCallback onChange;

  /// It failed when a tile is missing, with no old image.
  LayerState get state {
    if (_asked.isNotEmpty && _loaded.containsAll(_asked.keys)) return .ready;
    return _failed.isEmpty ? .loads : .failed;
  }

  @override
  ImageProvider getImageWithCancelLoadingSupport(
    TileCoordinates coordinates,
    TileLayer options,
    Future<void> cancelLoading,
  ) {
    final image = super.getImageWithCancelLoadingSupport(coordinates, options, cancelLoading);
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

    listener = ImageStreamListener(
      (image, _) {
        image.dispose();
        // The image can be there already, in the build of the layer.
        scheduleMicrotask(() => end(_loaded));
      },
      onError: (_, _) => scheduleMicrotask(() => end(_failed)),
    );
    stream.addListener(listener);
    return image;
  }

  /// The tile left the map: the step does not wait for it.
  void _forget(
    TileCoordinates coordinates,
    ImageProvider image,
  ) {
    if (!identical(_asked[coordinates], image)) return;
    _asked.remove(coordinates);
    _failed.remove(coordinates);
    _loaded.remove(coordinates);
    onChange();
  }
}
