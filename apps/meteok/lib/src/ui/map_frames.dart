/// The steps of a map, one after the other: the rain and the temperature.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/motion.dart';

import 'layer_state.dart';
import 'rain_view.dart';
import 'texts.dart';

/// The [layer] of the rain or of the temperature at one time. It is ready with
/// all its images: a part without its image would look like dry weather.
extension type const MapFrame._(
  ({Widget layer, LayerState state, DateTime time}) _value,
) {
  const MapFrame({
    required Widget layer,
    required LayerState state,
    required DateTime time,
  }) : this._((layer: layer, state: state, time: time));

  bool get isReady {
    return state == .ready;
  }

  Widget get layer {
    return _value.layer;
  }

  LayerState get state {
    return _value.state;
  }

  DateTime get time {
    return _value.time;
  }
}

/// The [frames] on the map, one after the other, in a loop, with a line for
/// each one and the time under it. Without animations, the one of [now] only.
class MapFrames extends StatefulWidget {
  const MapFrames({
    super.key,
    required this.frames,
    required this.now,
    required this.view,
  });

  /// The time of one frame on the screen.
  static const stepTime = Duration(seconds: 1);

  final List<MapFrame> frames;

  /// The index of the frame of now.
  final int now;

  /// It gives the icon and the words of the time.
  final RainView view;

  @override
  State<MapFrames> createState() {
    return _MapFramesState();
  }
}

/// The time that goes on: a line for each of the [count] frames, full to the
/// one on the screen. The line of [now] has its own color.
class MapProgress extends StatelessWidget {
  const MapProgress({
    super.key,
    required this.count,
    required this.now,
    required this.shown,
  });

  /// Between two lines.
  static const gap = 4.0;

  static const height = 5.0;

  /// The color of now, not the one of the lines. The track keeps it apart from
  /// the rain.
  static const nowColor = Color(0xFFFFB300);

  final int count;

  /// The frame of now, from 0.
  final int now;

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
      spacing: gap,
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

  Color _color(
    int line, {
    required Color full,
    required Color track,
  }) {
    final isNow = line == now;
    if (line <= shown) return isNow ? nowColor : full;
    // Now stays easy to find before its step.
    return isNow ? Color.alphaBlend(nowColor.withValues(alpha: 0.45), track) : track;
  }
}

/// The time of a map with one step, at its top left.
class MapTime extends StatelessWidget {
  const MapTime({
    super.key,
    required this.icon,
    required this.text,
  });

  static const left = 8.0;

  /// Under the lines of the steps, on each map: with or without the lines.
  static const top = 8.0 + MapProgress.height + 6;

  final IconData icon;

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: cardRadius,
        color: _behindTime(colors),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 8, vertical: 2),
        child: Row(
          mainAxisSize: .min,
          children: [
            Icon(icon, color: colors.onSurface, size: 16),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                text,
                style: TextTheme.of(context).labelLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The time of the frame on the screen, under its line and as wide as it. A
/// larger text gets smaller: it never goes out of its line.
class StepTime extends StatelessWidget {
  const StepTime({
    super.key,
    required this.count,
    required this.shown,
    required this.text,
  });

  final int count;

  /// The frame on the screen, from 0.
  final int shown;

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: MapProgress.gap,
      children: [
        for (var i = 0; i < count; i++)
          Expanded(
            child: i == shown
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: .circular(8),
                      color: _behindTime(ColorScheme.of(context)),
                    ),
                    child: Padding(
                      padding: const .all(2),
                      child: FittedBox(
                        fit: .scaleDown,
                        child: Text(
                          text,
                          style: TextTheme.of(context).labelLarge,
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}

class _MapFramesState extends State<MapFrames> {
  static const _margin = 8.0;

  late final AppLifecycleListener _lifecycle;

  /// The step of the loop. The map shows the first one from it with an image.
  var _step = 0;

  /// A timer, not a ticker: one build for each step, not for each frame.
  Timer? _timer;

  bool get _isReady {
    return widget.frames.any((frame) => frame.isReady);
  }

  int get _shown {
    final frames = widget.frames;
    var shown = _step % frames.length;
    // The image is late, or missing: the loop goes over its step.
    for (var i = 0; i < frames.length && !frames[shown].isReady; i++) {
      shown = (shown + 1) % frames.length;
    }
    return shown;
  }

  @override
  Widget build(BuildContext context) {
    final frames = widget.frames;
    final shown = _shown;
    final time = widget.view.timeText(context.texts, frames[shown].time);
    final moves = frames.length > 1 && !animationsOff(context);
    return Stack(
      fit: .expand,
      children: [
        IndexedStack(
          // The layers that are not on the screen load their images.
          index: _isReady ? shown : null,
          sizing: .expand,
          children: [for (final MapFrame(:layer) in frames) layer],
        ),
        if (_isReady && moves) ...[
          Positioned(
            left: _margin,
            right: _margin,
            top: _margin,
            child: MapProgress(
              count: frames.length,
              now: widget.now,
              shown: shown,
            ),
          ),
          Positioned(
            left: _margin,
            right: _margin,
            top: MapTime.top,
            child: StepTime(
              count: frames.length,
              shown: shown,
              text: time,
            ),
          ),
        ],
        if (_isReady && !moves)
          Positioned(
            left: MapTime.left,
            top: MapTime.top,
            child: MapTime(icon: widget.view.icon, text: time),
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
      _step = widget.now;
      return;
    }
    // Off under another screen, as a ticker.
    if (!TickerMode.valuesOf(context).enabled) return _stop();
    _timer ??= Timer.periodic(
      MapFrames.stepTime,
      (_) => setState(() => _step = _isReady ? _shown + 1 : 0),
    );
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }
}

/// Behind a time: it shows on the map and its colors.
Color _behindTime(ColorScheme colors) {
  return colors.surface.withValues(alpha: 0.85);
}
