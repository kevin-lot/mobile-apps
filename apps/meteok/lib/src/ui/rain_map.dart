/// The maps under the graphs: the rain around the place.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/motion.dart';

import '../place.dart';
import '../providers.dart';
import '../rain/arome.dart';
import 'rain_view.dart';
import 'settings_screen.dart';

/// The tiles of Plan IGN, for the whole of France, with no key.
const _planIgn =
    'https://data.geopf.fr/wmts?SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0'
    '&LAYER=GEOGRAPHICALGRIDSYSTEMS.PLANIGNV2&STYLE=normal&FORMAT=image/png'
    '&TILEMATRIXSET=PM&TILEMATRIX={z}&TILEROW={y}&TILECOL={x}';

/// The rain at one time, with no image while it loads or after an error.
typedef RainFrame = ({Uint8List? image, DateTime time});

double _rounded(double degrees) => (degrees * 100).round() / 100;

/// The corners of the image of the rain, for a map of [width] around [center].
/// Only the map is in Mercator: the rain is exact in the middle, not at the top.
({LatLng north, LatLng south}) _zone(LatLng center, double zoom, double width) {
  final longitudes = width / 256 * 360 / math.pow(2, zoom);
  final latitudes =
      longitudes * RainMap.height / width * math.cos(center.latitudeInRad);
  return (
    north: LatLng(
      center.latitude + latitudes / 2,
      center.longitude + longitudes / 2,
    ),
    south: LatLng(
      center.latitude - latitudes / 2,
      center.longitude - longitudes / 2,
    ),
  );
}

/// The rain of [frames] on the map, one after the other, in a loop, with a
/// line for each one. Without animations, the one in the middle only: now.
class RainFrames extends StatefulWidget {
  const RainFrames({super.key, required this.frames, required this.view});

  /// The time of one frame on the screen.
  static const stepTime = Duration(seconds: 1);

  /// At least one has an image.
  final List<RainFrame> frames;

  /// It gives the icon and the words of the time.
  final RainView view;

  @override
  State<RainFrames> createState() => _RainFramesState();
}

/// The map of the rain around [place], in its middle. The finger does not
/// move it: the place is where the phone is.
class RainMap extends StatelessWidget {
  const RainMap({super.key, required this.place, required this.view});

  static const height = 280.0;

  final Place place;

  final RainView view;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) => _SizedRainMap(
      // To about 1 km: the noise of the position does not build it again.
      center: LatLng(_rounded(place.latitude), _rounded(place.longitude)),
      view: view,
      // A zone with no width has no image.
      width: math.max(1, constraints.maxWidth),
    ),
  );
}

/// The time that goes on: a line for each of the [count] frames, full to the
/// one on the screen. The line in the middle is now: it has its own color.
class RainProgress extends StatelessWidget {
  const RainProgress({super.key, required this.count, required this.shown});

  static const height = 5.0;

  /// The color of now: not a color of the rain, and not the one of the lines.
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

  int get _shown {
    final frames = widget.frames;
    var shown = _step % frames.length;
    // The image is late, or missing: the loop goes over its step.
    for (var i = 0; i < frames.length && frames[shown].image == null; i++) {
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
          index: shown,
          sizing: .expand,
          children: [
            for (final (:image, :time) in frames)
              switch (image) {
                final image? => Image.memory(
                  image,
                  // A new time does not keep the image of the old one.
                  key: ValueKey(time),
                  fit: .fill,
                  gaplessPlayback: true,
                  opacity: const AlwaysStoppedAnimation(0.8),
                ),
                null => const SizedBox.shrink(),
              },
          ],
        ),
        if (frames.length > 1 && !animationsOff(context))
          Positioned(
            left: _margin,
            right: _margin,
            top: _margin,
            child: RainProgress(count: frames.length, shown: shown),
          ),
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
      (_) => setState(() => _step = _shown + 1),
    );
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }
}

/// The [RainMap] at the [width] of the screen: the images of the rain need it.
class _SizedRainMap extends ConsumerWidget {
  const _SizedRainMap({
    required this.center,
    required this.view,
    required this.width,
  });

  final LatLng center;

  final RainView view;

  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ColorScheme.of(context);
    final key = ref.watch(portalKeyProvider);
    // Not value: it keeps the answer for the old key.
    final refused = switch (ref.watch(portalKeyRefusedProvider(view.model))) {
      AsyncData(:final value) => value,
      _ => false,
    };
    final zone = _zone(center, view.zoom, width);
    // The models have cells of about 1.3 km: more pixels show nothing more.
    final pixels = width * MediaQuery.devicePixelRatioOf(context);
    final rain = [
      if (key != null && !refused)
        for (final step in view.steps(ref.watch(clockProvider)()))
          (
            image: ref.watch(
              rainImageProvider(
                aromeImage(
                  view.model,
                  north: zone.north,
                  south: zone.south,
                  time: step,
                  width: math.min(1024, pixels.round()),
                ),
              ),
            ),
            time: step,
          ),
    ];
    final frames = [
      for (final (:image, :time) in rain) (image: image.value, time: time),
    ];
    // Without a word, a map with no rain looks like dry weather.
    final unavailable =
        rain.isNotEmpty &&
        rain.every((step) => step.image.hasError && !step.image.hasValue);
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
                  // The map reads its center only once.
                  key: ValueKey((center, view)),
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: view.zoom,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      tileProvider: ref.watch(mapTilesProvider),
                      urlTemplate: _planIgn,
                      userAgentPackageName: 'me.kevinlot.meteok',
                    ),
                    if (frames.any((frame) => frame.image != null))
                      RainFrames(frames: frames, view: view),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (unavailable) ...[
          const SizedBox(height: 8),
          Text(
            'The rain on the map is not available now.',
            style: TextTheme.of(context).bodyMedium
                ?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
        if (key == null || refused) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  refused
                      ? 'Météo-France refused the API key for '
                            '${view.model.label}. Check it in the settings.'
                      : 'Enter the Météo-France API key to see the rain on '
                            'the map.',
                  style: TextTheme.of(context).bodyMedium
                      ?.copyWith(color: colors.onSurfaceVariant),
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
