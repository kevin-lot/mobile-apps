/// The maps under the graphs: the rain around the place.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/retry.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/motion.dart';

import '../place.dart';
import '../providers.dart';
import '../rain/arome.dart';
import '../rain/hourly_forecast.dart';
import 'rain_words.dart';
import 'settings_screen.dart';

/// The tiles of Plan IGN, for the whole of France, with no key.
const _planIgn =
    'https://data.geopf.fr/wmts?SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0'
    '&LAYER=GEOGRAPHICALGRIDSYSTEMS.PLANIGNV2&STYLE=normal&FORMAT=image/png'
    '&TILEMATRIXSET=PM&TILEMATRIX={z}&TILEROW={y}&TILECOL={x}';

final aromeProvider = Provider<AromeClient>(
  (ref) => AromeClient(
    ref.watch(httpClientProvider),
    key: ref.watch(portalKeyProvider),
  ),
);

/// The tiles of the map, with the client of the app: a map that goes closes
/// a client of its own, and the next map has no tiles.
final mapTilesProvider = Provider<TileProvider>(
  (ref) => NetworkTileProvider(
    httpClient: RetryClient(ref.watch(httpClientProvider)),
  ),
);

/// Météo-France refuses the key of the portal for a model: its map can show
/// no rain. False while it is not known, for example with no connection.
final portalKeyRefusedProvider = FutureProvider.family<bool, AromeModel>((
  ref,
  model,
) async {
  if (ref.watch(portalKeyProvider).isEmpty) return false;
  return ref.watch(aromeProvider).refusesKey(model, ref.watch(clockProvider)());
});

/// The image of the rain at an address. While it loads again, and after an
/// error, its last image stays.
final rainImageProvider = FutureProvider.autoDispose.family<Uint8List, Uri>((
  ref,
  address,
) {
  // To the next reading: a map that comes back, after a scroll or another
  // view, does not load it again.
  ref.keepAlive();
  return ref.watch(aromeProvider).image(address);
});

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

/// What a map shows. The less precise its forecast, the larger the map: a
/// rain that comes sooner or later is still on it.
enum RainMapTime {
  /// 45 minutes before and after now, about 80 km wide: where the showers go.
  now(
    icon: Icons.schedule,
    label: 'Map of the rain around you',
    model: .aromePi,
    zoom: 9,
  ),

  /// The middle of the next 24 hours, about 650 km wide.
  plus24(
    icon: Icons.today,
    label: 'Map of the rain in 12 hours',
    model: .arome,
    zoom: 6,
  ),

  /// The middle of the 24 hours after them, about 1300 km wide.
  plus48(
    icon: Icons.event,
    label: 'Map of the rain in 36 hours',
    model: .arome,
    zoom: 5,
  );

  const RainMapTime({
    required this.icon,
    required this.label,
    required this.model,
    required this.zoom,
  });

  /// Beside the time of the map, and on the button of the view: a clock for
  /// now, a calendar for the hours that can be on another day.
  final IconData icon;

  /// What a screen reader says.
  final String label;

  final AromeModel model;

  final double zoom;

  /// The times of its images, at [now].
  List<DateTime> steps(DateTime now) => switch (this) {
    RainMapTime.now => aromePiSteps(now),
    RainMapTime.plus24 => [RainPeriod.plus24.middle(now)],
    RainMapTime.plus48 => [RainPeriod.plus48.middle(now)],
  };

  /// The [step] on the map, with its day when it can be another one.
  String timeText(DateTime step) =>
      this == RainMapTime.now ? clock(step) : dayClock(step);
}

/// The rain of [frames] on the map, one after the other, in a loop, with a
/// line for each one. Without animations, the one in the middle only: now.
class RainFrames extends StatefulWidget {
  const RainFrames({super.key, required this.frames, required this.map});

  /// The time of one frame on the screen.
  static const stepTime = Duration(seconds: 1);

  /// At least one has an image.
  final List<RainFrame> frames;

  /// The map under them: it gives the icon and the words of the time.
  final RainMapTime map;

  @override
  State<RainFrames> createState() => _RainFramesState();
}

/// The map of the rain around [place], in its middle. The finger does not
/// move it: the place is where the phone is.
class RainMap extends StatelessWidget {
  const RainMap({super.key, required this.place, required this.time});

  static const height = 280.0;

  final Place place;

  final RainMapTime time;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) => _SizedRainMap(
      // To about 1 km: the noise of the position does not build it again.
      center: LatLng(_rounded(place.latitude), _rounded(place.longitude)),
      time: time,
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
            icon: widget.map.icon,
            text: widget.map.timeText(frames[shown].time),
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
    required this.time,
    required this.width,
  });

  final LatLng center;

  final RainMapTime time;

  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ColorScheme.of(context);
    final key = ref.watch(portalKeyProvider);
    // Not value: it keeps the answer for the old key.
    final refused = switch (ref.watch(portalKeyRefusedProvider(time.model))) {
      AsyncData(:final value) => value,
      _ => false,
    };
    final zone = _zone(center, time.zoom, width);
    // The models have cells of about 1.3 km: more pixels show nothing more.
    final pixels = width * MediaQuery.devicePixelRatioOf(context);
    final rain = [
      if (key.isNotEmpty && !refused)
        for (final step in time.steps(ref.watch(clockProvider)()))
          (
            image: ref.watch(
              rainImageProvider(
                aromeImage(
                  time.model,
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
          label: time.label,
          child: ExcludeSemantics(
            child: ClipRRect(
              borderRadius: .circular(12),
              child: SizedBox(
                height: RainMap.height,
                child: FlutterMap(
                  // The map reads its center only once.
                  key: ValueKey((center, time)),
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: time.zoom,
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
                      RainFrames(frames: frames, map: time),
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
        if (key.isEmpty || refused) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  refused
                      ? 'Météo-France refused the API key for '
                            '${time.model.label}. Check it in the settings.'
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
