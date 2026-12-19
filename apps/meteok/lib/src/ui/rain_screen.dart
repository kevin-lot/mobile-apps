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
import '../temperature/temperature_client.dart';
import 'app_logo.dart';
import 'base_map.dart';
import 'day_view.dart';
import 'headline_icon.dart';
import 'long_wait.dart';
import 'rain_icons.dart';
import 'rain_map.dart';
import 'rain_parts.dart';
import 'rain_view.dart';
import 'rain_words.dart';
import 'settings_screen.dart';
import 'temperature_map.dart';
import 'temperature_view.dart';
import 'view_skeleton.dart';

/// The text of a page of the temperature when its source gives none.
const noTemperature = 'No temperature for these hours.';

/// How often the forecast is read again while the screen is open: Rainbow has
/// new data each 10 minutes, and this reading finds them soon after.
const refreshPeriod = Duration(minutes: 5);

/// The first [data] load. Not after an error: the page tells it.
bool _loads(AsyncValue<Object> data) =>
    data.isLoading && !data.hasValue && !data.hasError;

/// The rows of the grid of views: a slide up shows the temperature.
enum ViewRow {
  rain('Rain'),
  temperature('Temperature');

  const ViewRow(this.title);

  /// The title of the screen.
  final String title;
}

/// The rain now or of a period of 24 hours: the bar at the bottom, or a slide
/// of the finger, changes the view.
class RainScreen extends ConsumerStatefulWidget {
  const RainScreen({super.key});

  /// The pages of the views, from left to right.
  static const columnsKey = ValueKey('columns');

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

/// A page with no scroll: the [notices], the [top], then the [map] in the
/// space left. In landscape, the map is at the right.
class _Fitted extends StatefulWidget {
  const _Fitted({required this.map, required this.notices, required this.top});

  /// Shown with the [top] only: without it, the map would take its place.
  final Widget? map;

  final Widget notices;

  final Widget? top;

  @override
  State<_Fitted> createState() => _FittedState();
}

class _FittedState extends State<_Fitted> {
  /// The map can be too small to show: then it does not.
  static const _smallestMap = 96.0;

  /// The map starts with the first top: before it, its size is not the last
  /// one, and it would load its layers two times.
  var _started = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .fromLTRB(screenMargin, 16, screenMargin, 16),
    child: LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth > box.maxHeight * 1.2;
        final top = widget.top;
        final map = (_started |= top != null) ? widget.map : null;
        // Hidden, not removed: the map keeps its tiles.
        final fit = map == null
            ? null
            : LayoutBuilder(
                builder: (context, space) => Offstage(
                  offstage: top == null || space.maxHeight < _smallestMap,
                  child: map,
                ),
              );
        final text = Column(
          crossAxisAlignment: .start,
          mainAxisSize: .min,
          children: [widget.notices, ?top],
        );
        if (wide) {
          return Row(
            crossAxisAlignment: .stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  // Never moves: a long text is cut, not scrolled.
                  physics: const NeverScrollableScrollPhysics(),
                  child: text,
                ),
              ),
              const SizedBox(width: 24),
              Expanded(child: fit ?? const SizedBox.shrink()),
            ],
          );
        }
        return Column(
          crossAxisAlignment: .stretch,
          children: [
            text,
            const SizedBox(height: 24),
            Expanded(child: fit ?? const SizedBox.shrink()),
          ],
        );
      },
    ),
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
    return ViewTop(
      graph: RainTimeline(now: now, steps: forecast.bars),
      headline: Headline(
        chip: time == null
            ? null
            : InfoChip(
                icon: Icons.schedule,
                text: clock(time),
                words: headlineTimeWords(summary, time),
              ),
        icon: HeadlineIcon(
          level: summaryLevel(summary),
          sign: summarySign(summary, sunIsUp: sunIsUp),
        ),
        text: headline(summary, now),
      ),
      place: place,
      updated: forecast.updated,
    );
  }
}

/// What the user must set, all together, then the problem of [error] if a card
/// does not tell it.
class _Notices extends ConsumerWidget {
  const _Notices({
    required this.error,
    required this.hasValue,
    required this.onReload,
    required this.view,
    this.temperature = false,
  });

  final Object? error;

  /// A forecast shows under the notices: a space keeps them apart.
  final bool hasValue;

  final VoidCallback onReload;

  /// The notices of the temperature: the key of the portal for the next hour
  /// too.
  final bool temperature;

  final RainView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final error = this.error;
    final place = ref.watch(placeProvider).error;
    final hasKey = ref.watch(rainbowKeyProvider) != null;
    final (String, VoidCallback)? location = switch (place) {
      LocationOff() => ('Turn on', openLocationSettings),
      LocationRefused(forever: true) => ('Open settings', openAppSettings),
      // A new reading shows the question of Android again.
      LocationRefused() => ('Allow access', onReload),
      _ => null,
    };
    final needsPortal = temperature || view.period != null;
    // Not value: it keeps the answer for the old key.
    final refused =
        needsPortal &&
        switch (ref.watch(portalKeyRefusedProvider)) {
          AsyncData(:final value) => value,
          _ => false,
        };
    final noPortalKey = needsPortal && ref.watch(portalKeyProvider) == null;
    final keyProblem = switch (error) {
      NoPortalKey() => null,
      _ when !hasKey && (!temperature || view.period != null) =>
        const NoRainbowKey(),
      SourceError(statusCode: 401 || 403) when !temperature => error,
      _ => null,
    };
    final what = temperature ? 'the temperature' : 'the rain on the map';
    final notices = [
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
      // The maps of AROME, and the temperature of the next hour, need the key
      // of the API portal.
      if (noPortalKey || refused)
        SetupCard(
          action: 'Enter the key',
          icon: Icons.key,
          onAction: () => Navigator.of(context)
              .push(SettingsScreen.route(target: SettingsScreen.portalKeyLine)),
          text: refused
              ? 'Météo-France refused the API key for AROME.'
              : 'Enter the Météo-France API key to see $what.',
        ),
      if (error != null && !needsUser(error) && error is! NoPortalKey)
        _Problem(error: error, onRetry: onReload),
    ];
    return Column(
      crossAxisAlignment: .start,
      children: [
        for (final (index, notice) in notices.indexed)
          Padding(
            padding: .only(
              bottom: index + 1 < notices.length
                  ? 8
                  : hasValue
                  ? 24
                  : 0,
            ),
            child: notice,
          ),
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

/// The page of the rain of [view]: notices, the graph, then the map, with no
/// scroll. It keeps its map while the app is open.
class _RainPage extends ConsumerStatefulWidget {
  const _RainPage({
    required this.forecast,
    required this.onReload,
    required this.view,
  });

  /// The last forecast: a page out of the screen reads none.
  final AsyncValue<Object> forecast;

  final VoidCallback onReload;

  final RainView view;

  @override
  ConsumerState<_RainPage> createState() => _RainPageState();
}

class _RainPageState extends ConsumerState<_RainPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final _RainPage(:forecast, :onReload, :view) = widget;
    final now = ref.watch(clockProvider)();
    final place = ref.watch(placeProvider).value;
    final name = place == null
        ? null
        : ref.watch(placeNameProvider(roundedPlace(place))).value;
    final isDay = place == null || sunIsUp(place, now);
    final graph = switch ((forecast.value, view.period)) {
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
    return _WaitingPage(
      map: place == null ? null : RainMap(place: place, view: view),
      notices: _Notices(
        error: forecast.error,
        hasValue: forecast.hasValue,
        onReload: onReload,
        view: view,
      ),
      shape: GraphShape.bars,
      shown: true,
      top: graph,
      waiting: _loads(forecast),
    );
  }
}

class _RainScreenState extends ConsumerState<RainScreen> {
  late final AppLifecycleListener _lifecycle;

  final _pages = PageController();

  var _view = RainView.now;

  /// The row of each column. The app always starts on the rain.
  var _row = ViewRow.rain;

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
      title: Text(_row.title),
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
        itemBuilder: (context, index) => _ViewColumn(
          onReload: _reload,
          onRow: (row) => setState(() => _row = row),
          pages: _pages,
          passes: _going != null && _going != RainView.values[index],
          row: _row,
          view: RainView.values[index],
        ),
        itemCount: RainView.values.length,
        key: RainScreen.columnsKey,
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
    if (_going != view || !mounted) return;
    setState(() => _going = null);
    // A finger can stop the slide on a page before the end.
    final page = _pages.hasClients ? _pages.page?.round() : null;
    if (page == null || page == _view.index) return;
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
    if (ref.read(baseMapStyleProvider).hasError) {
      ref.invalidate(baseMapStyleProvider);
    }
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

/// The page of the temperature of [view]: notices, the graph, then the map.
class _TemperaturePage extends ConsumerStatefulWidget {
  const _TemperaturePage({
    required this.onReload,
    required this.shown,
    required this.view,
  });

  final VoidCallback onReload;

  /// The page is on the screen: only then it reads its data.
  final bool shown;

  final RainView view;

  @override
  ConsumerState<_TemperaturePage> createState() => _TemperaturePageState();
}

class _TemperaturePageState extends ConsumerState<_TemperaturePage>
    with AutomaticKeepAliveClientMixin {
  /// The last data: a page out of the screen reads none.
  AsyncValue<Object> _last = const AsyncLoading();

  /// Shown once: its map keeps its data while the app is open.
  var _seen = false;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final view = widget.view;
    final period = view.period;
    _seen |= widget.shown;
    if (widget.shown) {
      _last = period == null
          ? ref.watch(nextHourTemperaturesProvider)
          : ref.watch(hourlyProvider);
    }
    final now = ref.watch(clockProvider)();
    final place = ref.watch(placeProvider).value;
    final name = place == null
        ? null
        : ref.watch(placeNameProvider(roundedPlace(place))).value;
    final top = switch ((_last.value, period)) {
      (final ({List<Temperature> steps, DateTime updated}) reading, null)
          when reading.steps.isNotEmpty =>
        TemperatureView(
          end: reading.steps.last.time,
          headline: degrees(reading.steps.first.value),
          place: name,
          start: reading.steps.first.time,
          steps: reading.steps,
          times: [for (final step in reading.steps) step.time],
          updated: reading.updated,
        ),
      (final HourlyForecast forecast, final period?) => _day(
        forecast,
        period,
        now: now,
        place: name,
      ),
      _ => null,
    };
    // The data came, with no temperature in it.
    final none = top == null && _last.hasValue && !_last.isLoading;
    final hasKey = ref.watch(temperatureProvider) != null;
    final (model, time) = switch (period) {
      null => (TemperatureModel.aromePi, TemperatureModel.aromePi.stepOf(now)),
      final period => (TemperatureModel.arome, period.middle(now)),
    };
    return _WaitingPage(
      notices: _Notices(
        error: _last.error,
        hasValue: _last.hasValue,
        onReload: widget.onReload,
        temperature: true,
        view: view,
      ),
      top: none
          ? Text(noTemperature, style: TextTheme.of(context).titleMedium)
          : top,
      shape: GraphShape.line,
      shown: _seen,
      // A page out of the screen does not move its skeleton.
      waiting: _seen && _loads(_last),
      map: place == null || !hasKey || !_seen
          ? null
          : TemperatureMap(
              icon: view.icon,
              label: view.temperatureMapLabel,
              model: model,
              place: place,
              time: time,
              timeText: view.timeText(time),
              zoom: view.zoom,
            ),
    );
  }

  Widget? _day(
    HourlyForecast forecast,
    RainPeriod period, {
    required DateTime now,
    required String? place,
  }) {
    final start = period.start(now);
    final end = start.add(RainPeriod.length);
    final steps = [
      for (final step in forecast.temperatures)
        if (!step.time.isBefore(start) && !step.time.isAfter(end)) step,
    ];
    final range = forecast.day(period, now).range;
    if (steps.isEmpty || range == null) return null;
    return TemperatureView(
      end: end,
      headline: '${degrees(range.lowest)} to ${degrees(range.highest)}',
      place: place,
      start: start,
      steps: steps,
      times: [for (var i = 0; i <= 4; i++) start.add(Duration(hours: 6 * i))],
      updated: forecast.updated,
    );
  }
}

/// The two pages of [view], one above the other: the rain, then the
/// temperature. A pull on the rain reads the forecast again.
class _ViewColumn extends ConsumerStatefulWidget {
  const _ViewColumn({
    required this.onReload,
    required this.onRow,
    required this.pages,
    required this.passes,
    required this.row,
    required this.view,
  });

  /// Reads the place and the forecast again.
  final VoidCallback onReload;

  /// The finger changed the row of this column.
  final ValueChanged<ViewRow> onRow;

  /// The columns: this one reads its data only while it is on the screen.
  final PageController pages;

  /// A tap on the bar slides to another view: this one only passes by.
  final bool passes;

  /// The row of all the columns.
  final ViewRow row;

  final RainView view;

  @override
  ConsumerState<_ViewColumn> createState() => _ViewColumnState();
}

class _ViewColumnState extends ConsumerState<_ViewColumn>
    with AutomaticKeepAliveClientMixin {
  late final _rows = PageController(initialPage: widget.row.index);

  /// The last forecast of the rain: a column out of the screen reads none.
  AsyncValue<Object> _last = const AsyncLoading();

  /// A part of the column is on the screen.
  var _shown = true;

  @override
  bool get wantKeepAlive => true;

  /// The forecast of the rain of the view.
  FutureProvider<Object> get _forecast =>
      widget.view.period == null ? rainProvider : hourlyProvider;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_shown) _last = ref.watch(_forecast);
    // The temperature of the next hour has its own reading.
    final temperature =
        _shown &&
        widget.row == ViewRow.temperature &&
        widget.view.period == null &&
        ref.watch(nextHourTemperaturesProvider).isLoading;
    final reads = _last.isLoading || temperature;
    return TickerMode(
      enabled: _shown && !widget.passes,
      child: LongWait(
        builder: (context, {required held}) => SpinningRefresh(
          // The icon fills the disc: its gradient reaches the edge.
          color: AppLogo.color,
          mark: const AppLogo(size: SpinningRefresh.size),
          onRefresh: _pull,
          refreshing: held,
          child: PageView(
            controller: _rows,
            onPageChanged: (index) => widget.onRow(ViewRow.values[index]),
            scrollDirection: .vertical,
            children: [
              // A page out of the screen keeps its map, and does not move.
              TickerMode(
                enabled: widget.row == ViewRow.rain,
                child: _RainPage(
                  forecast: _last,
                  onReload: widget.onReload,
                  view: widget.view,
                ),
              ),
              TickerMode(
                enabled: widget.row == ViewRow.temperature,
                child: _TemperaturePage(
                  onReload: widget.onReload,
                  shown: _shown && widget.row == ViewRow.temperature,
                  view: widget.view,
                ),
              ),
            ],
          ),
        ),
        starts: reads,
        waiting: reads,
      ),
    );
  }

  @override
  void didUpdateWidget(_ViewColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another column changed the row: this one follows it.
    final page = _rows.hasClients ? _rows.page?.round() : null;
    if (page == null || page == widget.row.index) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _rows.hasClients) _rows.jumpToPage(widget.row.index);
    });
  }

  @override
  void dispose() {
    widget.pages.removeListener(_follow);
    _rows.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    widget.pages.addListener(_follow);
  }

  void _follow() {
    final page = widget.pages.page;
    if (page == null) return;
    final shown = (page - widget.view.index).abs() < 1;
    if (shown == _shown) return;
    setState(() => _shown = shown);
  }

  Future<void> _pull() async {
    widget.onReload();
    // The screen shows the error: the indicator only waits.
    await ref.read(_forecast.future).then<void>((_) {}, onError: (_) {});
  }
}

/// A [_Fitted] page whose [top] is a [ViewSkeleton] while its data load. With
/// "Slow loading", from the first time that the page is [shown].
class _WaitingPage extends StatelessWidget {
  const _WaitingPage({
    required this.map,
    required this.notices,
    required this.shape,
    required this.shown,
    required this.top,
    required this.waiting,
  });

  final Widget? map;

  final Widget notices;

  final GraphShape shape;

  final bool shown;

  /// Null with no data: they load, or failed.
  final Widget? top;

  final bool waiting;

  @override
  Widget build(BuildContext context) => LongWait(
    builder: (context, {required held}) => _Fitted(
      map: map,
      notices: notices,
      // After an error, nothing holds the page.
      top: held && (waiting || top != null) ? ViewSkeleton(shape: shape) : top,
    ),
    starts: shown,
    waiting: waiting,
  );
}
