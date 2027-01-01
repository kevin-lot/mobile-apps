/// The animations of the tips on the views.
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/spinning_refresh.dart';
import 'package:shared_ui/tip_parts.dart';
import 'package:shared_ui/tips_page.dart';

import '../../rain/graph_hours.dart';
import '../../rain/hourly_forecast.dart';
import '../../rain/rain_forecast.dart';
import '../app_logo.dart';
import '../day_view.dart';
import '../hour_view.dart';
import '../rain_view.dart';
import '../rain_words.dart';
import '../temperature_view.dart';
import '../view_buttons.dart';
import '../view_skeleton.dart';
import 'small_phone.dart';
import 'tip_samples.dart';

const _dry = <RainLevel>[.dry, .dry, .dry, .dry, .dry, .dry, .dry, .dry, .dry, .dry, .dry, .dry];

const _rainSoon = <RainLevel>[
  .dry,
  .dry,
  .dry,
  .dry,
  .light,
  .light,
  .moderate,
  .heavy,
  .moderate,
  .moderate,
  .light,
  .dry,
];

/// Swipes to the side change the view, then a pull refreshes it.
class ViewsTip extends StatelessWidget {
  const ViewsTip(
    this.time, {
    super.key,
  });

  /// The two gestures are long: they run faster than alone.
  static const _speed = 1.2;

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    return TipScenes(
      TipTime(time.seconds * _speed),
      scenes: const [
        TipScene(builder: _ChangeView.new, seconds: 6.6),
        TipScene(builder: _Refresh.new, seconds: 5.4),
      ],
    );
  }
}

/// Three swipes: from the rain of now to the temperature.
class _ChangeView extends StatelessWidget {
  const _ChangeView(this.time);

  /// The start of each swipe.
  static const _swipes = [1.0, 2.8, 4.6];

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    var at = 0.0;
    var down = 0.0;
    var moved = 0.0;
    for (final start in _swipes) {
      final part = time.progress(from: start, to: start + 0.6);
      at += part;
      down += time.visible(from: start - 0.4, to: start + 0.8);
      if (time.seconds < start + 0.8) {
        moved = part;
        break;
      }
    }
    final page = at.round();
    final now = sampleNow;
    final temperatures = sampleTemperatures();
    final times = [for (final step in temperatures) step.time];
    final views = [
      _Rain(levels: _rainSoon, updated: now),
      const _Day(.plus24),
      const _Day(.plus48),
      TemperatureView(
        headline: degreesText(temperatures.first.value),
        hours: GraphHours(
          end: times.last,
          start: times.first,
          times: times,
        ),
        place: sampleTown,
        steps: temperatures,
        updated: now,
      ),
    ];
    return SmallPhone(
      kind: ViewKind.values[page ~/ RainView.values.length],
      over: [
        TipFinger(
          at: Offset(300 - 200 * moved, 300),
          down: down.clamp(0, 1),
        ),
      ],
      view: RainView.values[page % RainView.values.length],
      children: [
        for (final (place, view) in views.indexed)
          if ((place - at).abs() < 1)
            // If not, the bars of a graph turn into the ones of the next view.
            SmallPage(
              beside: place - at,
              key: ValueKey(place),
              child: view,
            ),
      ],
    );
  }
}

/// The sample of +24 h or of +48 h.
class _Day extends StatelessWidget {
  const _Day(this.period);

  final RainPeriod period;

  @override
  Widget build(BuildContext context) {
    return DayView(
      day: sampleHours().day(period, sampleNow),
      now: sampleNow,
      period: period,
      place: sampleTown,
      sunIsUp: true,
      updated: sampleNow,
    );
  }
}

/// The sample of the next hour.
class _Rain extends StatelessWidget {
  const _Rain({
    required this.levels,
    required this.updated,
  });

  final List<RainLevel> levels;
  final DateTime updated;

  @override
  Widget build(BuildContext context) {
    return HourView(
      forecast: sampleRain(levels: levels, updated: updated),
      now: sampleNow,
      place: sampleTown,
      sunIsUp: true,
    );
  }
}

/// A pull brings the logo down, and a new forecast comes.
class _Refresh extends StatelessWidget {
  const _Refresh(this.time);

  final TipTime time;

  @override
  Widget build(BuildContext context) {
    final pulled = time.progress(from: 0.9, to: 1.7);
    return SmallPhone(
      over: [
        TipFinger(
          at: Offset(290, 150 + 130 * pulled),
          down: time.visible(from: 0.5, to: 2.1),
        ),
      ],
      children: [
        SmallPage(
          child: switch (time.seconds) {
            < 1.9 => _Rain(
              levels: _rainSoon,
              updated: sampleNow.subtract(const Duration(minutes: 20)),
            ),
            < 4 => const ViewSkeleton(shape: .bars),
            _ => _Rain(levels: _dry, updated: sampleNow),
          },
        ),
        TipRefresh(
          color: AppLogo.color,
          mark: const AppLogo(size: SpinningRefresh.size),
          pulled: pulled,
          shown: time.visible(from: 0.9, to: 4.2),
          // One turn each second, from the end of the pull.
          turns: time.seconds < 1.9 ? 0 : time.seconds - 1.9,
          width: SmallPhone.size.width,
        ),
      ],
    );
  }
}
