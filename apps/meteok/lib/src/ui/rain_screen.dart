/// The main screen of the app: the rain where the phone is, in the next hour
/// and in the next 48 hours.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/home_bar.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/spinning_refresh.dart';

import '../place.dart';
import '../providers.dart';
import '../rain/hourly_forecast.dart';
import '../rain/rain_forecast.dart';
import '../rain/source_error.dart';
import '../sun.dart';
import 'app_logo.dart';
import 'day_view.dart';
import 'headline_icon.dart';
import 'rain_icons.dart';
import 'rain_map.dart';
import 'rain_parts.dart';
import 'rain_view.dart';
import 'rain_words.dart';
import 'settings_screen.dart';

/// How often the forecast is read again while the screen is open: Rainbow has
/// new data each 10 minutes, and this reading finds them soon after.
const refreshPeriod = Duration(minutes: 5);

/// The rain now or of a period of 24 hours: the bar at the bottom changes the view.
class RainScreen extends ConsumerStatefulWidget {
  const RainScreen({super.key});

  @override
  ConsumerState<RainScreen> createState() => _RainScreenState();
}

/// The graph of the next hour: the width of a bar is the length of its step.
class RainTimeline extends StatelessWidget {
  const RainTimeline({super.key, required this.now, required this.steps});

  final DateTime now;

  final List<RainStep> steps;

  @override
  Widget build(BuildContext context) => RainGraph(
    bars: [
      for (final step in steps)
        Expanded(
          flex: step.length.inMinutes.clamp(1, 60),
          child: RainBar(level: step.level, past: !step.end.isAfter(now)),
        ),
    ],
    times: [Text(clock(steps.first.start)), Text(clock(steps.last.end))],
    words: timelineWords(steps),
  );
}

/// A view in the bar at the bottom. [NavigationDestination] puts its tooltip
/// at its own place: this one is at the place of the theme.
class _Destination extends StatelessWidget {
  const _Destination({required this.icon, required this.label});

  final IconData icon;

  final String label;

  @override
  Widget build(BuildContext context) => Tooltip(
    // The label already says it.
    excludeFromSemantics: true,
    message: label,
    child: NavigationDestination(icon: Icon(icon), label: label, tooltip: ''),
  );
}

class _Forecast extends StatelessWidget {
  const _Forecast({
    required this.forecast,
    required this.now,
    required this.place,
    required this.sunIsUp,
  });

  final RainForecast forecast;

  final DateTime now;

  /// The name of the place, when it is known.
  final String? place;

  final bool sunIsUp;

  @override
  Widget build(BuildContext context) {
    final summary = forecast.summary(now);
    final time = headlineTime(summary);
    return Column(
      crossAxisAlignment: .start,
      children: [
        PlaceLine(place: place, updated: forecast.updated),
        const SizedBox(height: 32),
        Headline(
          chip: time == null
              ? null
              : InfoChip(
                  icon: Icons.schedule,
                  text: clock(time),
                  words: headlineTimeWords(summary, time),
                ),
          level: summaryLevel(summary),
          sign: summarySign(summary, sunIsUp: sunIsUp),
          text: headline(summary, now),
        ),
        const SizedBox(height: 32),
        RainTimeline(now: now, steps: forecast.bars),
      ],
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({
    required this.error,
    required this.onRetry,
    required this.onSettings,
  });

  final Object error;

  final VoidCallback onRetry;

  /// Opens the settings of Meteok: the user can change the key there.
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final settings = switch (error) {
      LocationOff() => openLocationSettings,
      LocationRefused(forever: true) => openAppSettings,
      NoRainbowKey() || SourceError(statusCode: 401 || 403) => onSettings,
      _ => null,
    };
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(problem(error), style: TextTheme.of(context).titleMedium),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            if (settings != null)
              FilledButton(
                onPressed: settings,
                child: const Text('Open settings'),
              ),
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('Try again'),
            ),
          ],
        ),
      ],
    );
  }
}

class _RainScreenState extends ConsumerState<RainScreen> {
  late final AppLifecycleListener _lifecycle;

  final _scroll = ScrollController();

  var _view = RainView.now;

  Timer? _refresh;

  Timer? _tick;

  /// The forecast of the view.
  FutureProvider<Object> get _forecast =>
      _view.period == null ? rainProvider : hourlyProvider;

  @override
  Widget build(BuildContext context) {
    final forecast = ref.watch(_forecast);
    final now = ref.watch(clockProvider)();
    return Scaffold(
      appBar: homeBar(
        context,
        logo: (size) => AppLogo(size: size),
        onSettings: _openSettings,
        title: const Text('Rain'),
      ),
      bottomNavigationBar: NavigationBar(
        destinations: [
          for (final view in RainView.values)
            _Destination(icon: view.icon, label: view.label),
        ],
        onDestinationSelected: (index) => _open(RainView.values[index]),
        selectedIndex: _view.index,
      ),
      body: SafeArea(
        child: SpinningRefresh(
          // The icon fills the disc: its gradient reaches the edge.
          color: AppLogo.color,
          mark: const AppLogo(size: SpinningRefresh.size),
          onRefresh: _pull,
          refreshing: forecast.isLoading,
          child: ListView(
            controller: _scroll,
            // Pull-to-refresh needs it scrollable even when it fits.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const .fromLTRB(screenMargin, 16, screenMargin, 24),
            children: [
              // Above the old forecast: the user must know it is not new.
              if (forecast.error case final error?) ...[
                _Problem(
                  error: error,
                  onRetry: _reload,
                  onSettings: _openSettings,
                ),
                if (forecast.hasValue) const SizedBox(height: 32),
              ],
              ..._content(forecast.value, now),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _scroll.dispose();
    _stopTimers();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Not onResume: a dialog of Android, as the permission, also resumes.
    _lifecycle = AppLifecycleListener(onHide: _stopTimers, onShow: _show);
    _startTimers();
  }

  List<Widget> _content(Object? forecast, DateTime now) {
    final place = ref.watch(placeProvider).value;
    final name = place == null
        ? null
        : ref.watch(placeNameProvider(roundedPlace(place))).value;
    final isDay = place == null || sunIsUp(place, now);
    final graph = switch ((forecast, _view.period)) {
      (final RainForecast forecast, _) => _Forecast(
        forecast: forecast,
        now: now,
        place: name,
        sunIsUp: isDay,
      ),
      (final HourlyForecast forecast, final period?) => DayView(
        day: forecast.day(period, now),
        now: now,
        period: period,
        place: name,
        sunIsUp: isDay,
        updated: forecast.updated,
      ),
      _ => null,
    };
    return [
      ?graph,
      // Under the graph, with the place of the forecast. Hidden without it, and
      // not removed: the maps keep their tiles.
      if (place != null)
        Offstage(
          key: const ValueKey(RainMap),
          offstage: graph == null,
          child: Padding(
            padding: const .only(top: 24),
            child: RainMap(place: place, view: _view),
          ),
        ),
    ];
  }

  void _open(RainView view) {
    if (view == _view) return;
    setState(() => _view = view);
    // Each view starts at its top.
    _scroll.jumpTo(0);
  }

  Future<void> _openSettings() =>
      Navigator.of(context).push(SettingsScreen.route());

  Future<void> _pull() async {
    _reload();
    // The screen shows the error: the indicator only waits.
    await ref.read(_forecast.future).then<void>((_) {}, onError: (_) {});
  }

  // The phone can move: a new forecast also needs a new place.
  void _reload() {
    // Before the new place: the name of the old one is there, or failed.
    final place = ref.read(placeProvider).value;
    if (place != null) {
      final name = placeNameProvider(roundedPlace(place));
      if (ref.read(name).hasError) ref.invalidate(name);
    }
    ref.invalidate(placeProvider);
    ref.invalidate(snapshotProvider);
    // A key of the portal can expire. The images of AROME follow this reading.
    ref.invalidate(portalKeyRefusedProvider);
  }

  void _show() {
    _reload();
    _startTimers();
  }

  void _startTimers() {
    _stopTimers();
    _refresh = Timer.periodic(refreshPeriod, (_) => _reload());
    // The minutes of the headline change while the forecast stays.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  void _stopTimers() {
    _refresh?.cancel();
    _tick?.cancel();
  }
}
