/// The main screen of the app: the rain where the phone is, in the next hour
/// and in the next 48 hours.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/home_bar.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/motion.dart';
import 'package:shared_ui/setup_card.dart';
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

/// The rain now or of a period of 24 hours: the bar at the bottom, or a slide
/// of the finger, changes the view.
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

/// A problem that the user cannot set: only a new try can help.
class _Problem extends StatelessWidget {
  const _Problem({required this.error, required this.onRetry});

  final Object error;

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    children: [
      Text(problem(error), style: TextTheme.of(context).titleMedium),
      const SizedBox(height: 16),
      FilledButton.tonal(onPressed: onRetry, child: const Text('Try again')),
    ],
  );
}

class _RainScreenState extends ConsumerState<RainScreen> {
  late final AppLifecycleListener _lifecycle;

  final _pages = PageController();

  var _view = RainView.now;

  /// The view of a tap on the bar, while the pages slide to it.
  RainView? _going;

  Timer? _refresh;

  Timer? _tick;

  @override
  Widget build(BuildContext context) => Scaffold(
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
      // The finger slides the views, in the order of the bar.
      child: PageView.builder(
        controller: _pages,
        itemBuilder: (context, index) => _ViewPage(
          onReload: _reload,
          pages: _pages,
          view: RainView.values[index],
        ),
        itemCount: RainView.values.length,
        onPageChanged: _onPage,
      ),
    ),
  );

  @override
  void dispose() {
    _lifecycle.dispose();
    _pages.dispose();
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

  void _onPage(int index) {
    // The pages between pass by: the bar shows the end at once.
    if (_going != null) return;
    setState(() => _view = RainView.values[index]);
  }

  Future<void> _open(RainView view) async {
    if (view == _view) return;
    setState(() => _view = _going = view);
    final duration = motionDuration(context, Durations.medium4);
    if (duration == Duration.zero) _pages.jumpToPage(view.index);
    if (duration > Duration.zero) {
      await _pages.animateToPage(
        view.index,
        curve: Easing.standard,
        duration: duration,
      );
    }
    if (_going != view) return;
    _going = null;
    // A finger can stop the slide on a page before the end.
    final page = _pages.hasClients ? _pages.page?.round() : null;
    if (!mounted || page == null || page == _view.index) return;
    setState(() => _view = RainView.values[page]);
  }

  Future<void> _openSettings() =>
      Navigator.of(context).push(SettingsScreen.route());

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

/// The page of [view]. It keeps its map while the app is open, and goes back
/// to its top when it leaves the screen.
class _ViewPage extends ConsumerStatefulWidget {
  const _ViewPage({
    required this.onReload,
    required this.pages,
    required this.view,
  });

  /// Reads the place and the forecast again.
  final VoidCallback onReload;

  /// The pages of the views: this one moves only while it is on the screen.
  final PageController pages;

  final RainView view;

  @override
  ConsumerState<_ViewPage> createState() => _ViewPageState();
}

class _ViewPageState extends ConsumerState<_ViewPage>
    with AutomaticKeepAliveClientMixin {
  final _scroll = ScrollController();

  /// The last forecast: a page out of the screen reads none.
  AsyncValue<Object> _last = const AsyncLoading();

  /// A part of the page is on the screen.
  var _shown = true;

  @override
  bool get wantKeepAlive => true;

  /// The forecast of the view.
  FutureProvider<Object> get _forecast =>
      widget.view.period == null ? rainProvider : hourlyProvider;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_shown) _last = ref.watch(_forecast);
    final forecast = _last;
    final now = ref.watch(clockProvider)();
    final notices = _notices(forecast.error);
    return TickerMode(
      enabled: _shown,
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
            for (final (index, notice) in notices.indexed)
              Padding(
                padding: .only(
                  bottom: index + 1 < notices.length
                      ? 8
                      : forecast.hasValue
                      ? 32
                      : 0,
                ),
                child: notice,
              ),
            ..._content(forecast.value, now),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    widget.pages.removeListener(_follow);
    _scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    widget.pages.addListener(_follow);
  }

  List<Widget> _content(Object? forecast, DateTime now) {
    final place = ref.watch(placeProvider).value;
    final name = place == null
        ? null
        : ref.watch(placeNameProvider(roundedPlace(place))).value;
    final isDay = place == null || sunIsUp(place, now);
    final graph = switch ((forecast, widget.view.period)) {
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
            child: RainMap(place: place, view: widget.view),
          ),
        ),
    ];
  }

  void _follow() {
    final page = widget.pages.page;
    if (page == null) return;
    final shown = (page - widget.view.index).abs() < 1;
    if (shown == _shown) return;
    // Out of the screen: it comes back at its top.
    if (!shown && _scroll.hasClients) _scroll.jumpTo(0);
    setState(() => _shown = shown);
  }

  /// What the user must set, all together, then the problem of [error] if a card
  /// does not tell it.
  List<Widget> _notices(Object? error) {
    final place = ref.watch(placeProvider).error;
    final hasKey = ref.watch(rainbowKeyProvider) != null;
    final (String, VoidCallback)? location = switch (place) {
      LocationOff() => ('Turn on', openLocationSettings),
      LocationRefused(forever: true) => ('Open settings', openAppSettings),
      // A new reading shows the question of Android again.
      LocationRefused() => ('Allow access', widget.onReload),
      _ => null,
    };
    final isLater = widget.view.period != null;
    // Not value: it keeps the answer for the old key.
    final refused =
        isLater &&
        switch (ref.watch(portalKeyRefusedProvider)) {
          AsyncData(:final value) => value,
          _ => false,
        };
    final noPortalKey = isLater && ref.watch(aromeProvider) == null;
    final keyProblem = switch (error) {
      _ when !hasKey => const NoRainbowKey(),
      SourceError(statusCode: 401 || 403) => error,
      _ => null,
    };
    return [
      if (location case (final action, final onAction))
        SetupCard(
          action: action,
          icon: Icons.location_on_outlined,
          onAction: onAction,
          text: problem(place!),
        ),
      if (keyProblem != null)
        SetupCard(
          action: 'Enter the key',
          icon: Icons.key,
          onAction: () => Navigator.of(
            context,
          ).push(SettingsScreen.route(target: SettingsScreen.rainbowKeyLine)),
          text: problem(keyProblem),
        ),
      // The maps of +24 h and +48 h need the key of the API portal.
      if (noPortalKey || refused)
        SetupCard(
          action: 'Enter the key',
          icon: Icons.key,
          onAction: () => Navigator.of(context)
              .push(SettingsScreen.route(target: SettingsScreen.portalKeyLine)),
          text: refused
              ? 'Météo-France refused the API key for AROME.'
              : 'Enter the Météo-France API key to see the rain on the map.',
        ),
      if (error != null && !needsUser(error))
        _Problem(error: error, onRetry: widget.onReload),
    ];
  }

  Future<void> _pull() async {
    widget.onReload();
    // The screen shows the error: the indicator only waits.
    await ref.read(_forecast.future).then<void>((_) {}, onError: (_) {});
  }
}
