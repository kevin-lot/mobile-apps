/// The first screen: the rain, then the temperature. Each one has a view of the
/// next hour, of +24 h and of +48 h.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/content_message.dart';
import 'package:shared_ui/home_bar.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/motion.dart';
import 'package:shared_ui/setup_card.dart';
import 'package:shared_ui/spinning_refresh.dart';

import '../key_source.dart';
import '../place.dart';
import '../providers.dart';
import '../rain/graph_hours.dart';
import '../rain/hourly_forecast.dart';
import '../rain/rain_forecast.dart';
import '../rain/source_failure.dart';
import '../sun.dart';
import '../temperature/temperature_client.dart';
import 'app_logo.dart';
import 'base_map.dart';
import 'day_view.dart';
import 'headline_icon.dart';
import 'keys_screen.dart';
import 'long_wait.dart';
import 'place_map.dart';
import 'place_menu.dart';
import 'rain_icons.dart';
import 'rain_map.dart';
import 'rain_parts.dart';
import 'rain_view.dart';
import 'rain_words.dart';
import 'settings_screen.dart';
import 'temperature_map.dart';
import 'temperature_view.dart';
import 'texts.dart';
import 'view_skeleton.dart';

/// What the user can do when the app has no location.
extension type const _LocationAction._(
  ({String label, VoidCallback onAction}) _value,
) {
  const _LocationAction({
    required String label,
    required VoidCallback onAction,
  }) : this._((label: label, onAction: onAction));

  String get label {
    return _value.label;
  }

  VoidCallback get onAction {
    return _value.onAction;
  }
}

/// How often the forecast is read again while the screen is open: Rainbow has
/// new data each 10 minutes, and this reading finds them soon after.
const refreshPeriod = Duration(minutes: 5);

/// What a view shows. The views of the rain come first, then the others.
enum ViewKind {
  rain,
  temperature;

  /// On its button.
  String label(MeteokTexts texts) {
    return switch (this) {
      rain => texts.rain,
      temperature => texts.temperature,
    };
  }
}

/// The six views, in one row: a slide of the finger, the buttons at the top or
/// the bar at the bottom change the view.
class RainScreen extends ConsumerStatefulWidget {
  const RainScreen({super.key});

  /// The pages of the views, from left to right.
  static const viewsKey = ValueKey('views');

  @override
  ConsumerState<RainScreen> createState() {
    return _RainScreenState();
  }
}

/// A view in the bar at the bottom. [NavigationDestination] puts its tooltip
/// at its own place: this one is at the place of the theme.
class _Destination extends StatelessWidget {
  const _Destination({
    required this.icon,
    required this.label,
  });

  final IconData icon;

  final String label;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      // The label already says it.
      excludeFromSemantics: true,
      message: label,
      child: NavigationDestination(
        icon: Icon(icon),
        label: label,
        tooltip: '',
      ),
    );
  }
}

/// A page with no scroll: the [notices], the [top], then the [map] in the
/// space left. In landscape, the map or the [message] is at the right.
class _Fitted extends StatefulWidget {
  const _Fitted({
    required this.map,
    required this.message,
    required this.notices,
    required this.top,
  });

  /// Shown with the [top] only: without it, the map would take its place.
  final Widget? map;

  /// In place of the [top] and of the map.
  final Widget? message;

  final Widget notices;

  final Widget? top;

  @override
  State<_Fitted> createState() {
    return _FittedState();
  }
}

class _FittedState extends State<_Fitted> {
  /// The map can be too small to show: then it does not.
  static const _smallestMap = 96.0;

  /// The map starts with the first top: before it, its size is not the last
  /// one, and it would load its layers two times.
  var _started = false;

  /// The map keeps its tiles when a message comes or goes.
  final _mapKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .fromLTRB(screenMargin, 16, screenMargin, 16),
      child: LayoutBuilder(
        builder: (context, box) {
          final message = widget.message;
          final wide = box.maxWidth > box.maxHeight * 1.2;
          final top = widget.top;
          if (top != null) _started = true;
          final map = _started ? widget.map : null;
          // Hidden, not removed: the map keeps its tiles.
          final fit = map == null
              ? null
              : LayoutBuilder(
                  builder: (context, space) => Offstage(
                    offstage: top == null || space.maxHeight < _smallestMap,
                    child: map,
                  ),
                  key: _mapKey,
                );
          final text = Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [widget.notices, ?top],
          );
          final rest = message == null
              ? fit ?? const SizedBox.shrink()
              : Stack(fit: .expand, children: [?fit, message]);
          if (wide) {
            final half = (box.maxWidth - 24) / 2;
            return Row(
              crossAxisAlignment: .stretch,
              children: [
                ConstrainedBox(
                  // With no card, a message is in the middle of the page.
                  constraints: BoxConstraints(
                    maxWidth: half,
                    minWidth: message == null ? half : 0,
                  ),
                  child: SingleChildScrollView(
                    // Never moves: a long text is cut, not scrolled.
                    physics: const NeverScrollableScrollPhysics(),
                    child: text,
                  ),
                ),
                if (message == null) const SizedBox(width: 24),
                Expanded(child: rest),
              ],
            );
          }
          return Column(
            crossAxisAlignment: .stretch,
            children: [
              text,
              const SizedBox(height: 24),
              Expanded(child: rest),
            ],
          );
        },
      ),
    );
  }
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
      graph: RainGraph(
        hours: forecast.hours,
        now: now,
        steps: forecast.bars,
      ),
      headline: Headline(
        chip: time == null
            ? null
            : InfoChip(
                icon: Icons.schedule,
                text: clock(time),
                words: context.texts.headlineTimeWords(summary, time),
              ),
        icon: HeadlineIcon(
          level: summaryLevel(summary),
          sign: summarySign(summary, sunIsUp: sunIsUp),
        ),
        text: context.texts.headline(summary, now),
      ),
      place: place,
      updated: forecast.updated,
    );
  }
}

/// The key of [source] is missing or refused: opens the page of the keys.
class _KeyCard extends StatelessWidget {
  const _KeyCard({
    required this.source,
    required this.text,
  });

  final KeySource source;

  final String text;

  @override
  Widget build(BuildContext context) {
    return SetupCard(
      action: context.texts.enterKey,
      icon: Icons.key,
      onAction: () => Navigator.of(context).push(KeysScreen.route(target: source)),
      text: text,
    );
  }
}

/// What the user must set, all together, then the problem of [error] above
/// what still shows, if a card does not tell it.
class _Notices extends ConsumerWidget {
  const _Notices({
    required this.error,
    required this.hasContent,
    required this.hasTop,
    required this.onReload,
    required this.view,
    this.temperature = false,
  });

  final Object? error;

  /// An old forecast or the map shows. If not, the problem takes their place.
  final bool hasContent;

  /// A graph shows under the notices: a space keeps them apart.
  final bool hasTop;

  final VoidCallback onReload;

  /// The notices of the temperature: the key of the portal for the next hour
  /// too.
  final bool temperature;

  final RainView view;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final error = this.error;
    final place = ref.watch(placeProvider).error;
    final hasKey = ref.watch(rainbowKeyProvider) != null;
    final _LocationAction? location = switch (place) {
      LocationOff() => _LocationAction(
        label: context.texts.turnOn,
        onAction: openLocationSettings,
      ),
      LocationRefused(forever: true) => _LocationAction(
        label: context.texts.openSettings,
        onAction: openAppSettings,
      ),
      // A new reading shows the question of Android again.
      LocationRefused() => _LocationAction(
        label: context.texts.allowAccess,
        onAction: onReload,
      ),
      _ => null,
    };
    final needsPortal = temperature || view.period != null;
    // The temperature of the next hour is from Météo-France, all the other
    // forecasts are from Rainbow.
    final fromPortal = temperature && view.period == null;
    // A key can open AROME and not AROME-PI: only this forecast tells it.
    final noAromePi = switch (error) {
      KeyRefused(source: .portal) => true,
      _ => false,
    };
    final refused = needsPortal && isPortalKeyRefused(ref);
    final noPortalKey = needsPortal && ref.watch(portalKeyProvider) == null;
    final keyProblem = switch (error) {
      _ when !hasKey && !fromPortal => const NoKey(.rainbow),
      KeyRefused(source: .rainbow) => error,
      _ => null,
    };
    final notices = [
      if (place != null)
        if (location case _LocationAction(:final label, :final onAction))
          SetupCard(
            action: label,
            icon: Icons.location_on_outlined,
            onAction: onAction,
            text: context.texts.problem(place),
          ),
      // A saved place needs no location.
      if (place is LocationFailure)
        SetupCard(
          action: context.texts.choosePlace,
          icon: Icons.place_outlined,
          onAction: () => unawaited(choosePlace(context)),
          text: context.texts.weatherOfSavedPlace,
        ),
      if (keyProblem != null)
        _KeyCard(
          source: .rainbow,
          text: context.texts.problem(keyProblem),
        ),
      // The maps of AROME, and the temperature of the next hour, need the key
      // of the API portal.
      if (noPortalKey || noAromePi || refused)
        _KeyCard(
          source: .portal,
          text: switch ((noAromePi, refused)) {
            (true, _) => context.texts.aromePiRefused,
            (_, true) => context.texts.aromeRefused,
            _ when temperature => context.texts.enterKeyForTemperature,
            _ => context.texts.enterKeyForRainMap,
          },
        ),
      if (hasContent && error != null && !needsUser(error)) _Problem(error: error, onRetry: onReload),
    ];
    return Column(
      crossAxisAlignment: .start,
      children: [
        for (final (index, notice) in notices.indexed)
          Padding(
            padding: .only(
              bottom: index + 1 < notices.length
                  ? 8
                  : hasTop
                  ? 24
                  : 0,
            ),
            child: notice,
          ),
      ],
    );
  }
}

/// A problem that the user cannot set, above what still shows: only a new try
/// can help.
class _Problem extends StatelessWidget {
  const _Problem({
    required this.error,
    required this.onRetry,
  });

  final Object error;

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          context.texts.problem(error),
          style: TextTheme.of(context).titleMedium,
        ),
        const SizedBox(height: 16),
        TryAgainButton(onPressed: onRetry),
      ],
    );
  }
}

class _RainScreenState extends ConsumerState<RainScreen> {
  late final AppLifecycleListener _lifecycle;

  final _pages = PageController();

  /// The page of the view on the screen. The app starts on the rain of now.
  var _page = 0;

  /// The page of a tap on a button, while the others pass by.
  int? _going;

  Timer? _refresh;

  Timer? _tick;

  ViewKind get _kind {
    return ViewKind.values[_page ~/ RainView.values.length];
  }

  RainView get _view {
    return RainView.values[_page % RainView.values.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: homeBar(
        context,
        logo: (size) => AppLogo(size: size),
        onSettings: _openSettings,
        title: SegmentedButton<ViewKind>(
          onSelectionChanged: (kinds) => _open(kinds.single, _view),
          segments: [
            for (final kind in ViewKind.values)
              ButtonSegment(
                label: Text(kind.label(context.texts)),
                value: kind,
              ),
          ],
          selected: {_kind},
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
        ),
      ),
      body: SafeArea(
        child: PageView.builder(
          controller: _pages,
          itemBuilder: (context, index) => _ViewPage(
            index: index,
            kind: ViewKind.values[index ~/ RainView.values.length],
            onReload: _reload,
            pages: _pages,
            passes: _going != null && _going != index,
            view: RainView.values[index % RainView.values.length],
          ),
          itemCount: ViewKind.values.length * RainView.values.length,
          key: RainScreen.viewsKey,
          onPageChanged: _onPage,
        ),
      ),
      bottomNavigationBar: NavigationBar(
        destinations: [
          for (final view in RainView.values)
            _Destination(
              icon: view.icon,
              label: view.label(context.texts),
            ),
        ],
        onDestinationSelected: (index) => _open(_kind, RainView.values[index]),
        selectedIndex: _view.index,
      ),
    );
  }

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
    // The pages between pass by: the buttons show the end at once.
    if (_going != null) return;
    setState(() => _page = index);
  }

  Future<void> _open(
    ViewKind kind,
    RainView view,
  ) async {
    final page = kind.index * RainView.values.length + view.index;
    if (page == _page) return;
    setState(() => _page = _going = page);
    final duration = motionDuration(context, Durations.medium4);
    if (duration == Duration.zero) _pages.jumpToPage(page);
    if (duration > Duration.zero) {
      await _pages.animateToPage(
        page,
        curve: Easing.standard,
        duration: duration,
      );
    }
    if (_going != page || !mounted) return;
    setState(() => _going = null);
    // A finger can stop the slide on a page before the end.
    final end = _pages.hasClients ? _pages.page?.round() : null;
    if (end == null || end == _page) return;
    setState(() => _page = end);
  }

  Future<void> _openSettings() {
    return Navigator.of(context).push(SettingsScreen.route());
  }

  // The phone can move: a new forecast also needs a new place.
  void _reload() {
    // Before the new place: the name of the old one is there, or failed.
    final place = ref.read(placeProvider).value;
    if (place != null) {
      final name = placeNameProvider(roundedPlace(place));
      if (ref.read(name).hasError) ref.invalidate(name);
    }
    // A saved place needs no location: its forecast is read again all the same.
    if (ref.read(shownPlaceProvider) == null) {
      ref.invalidate(devicePlaceProvider);
    }
    ref
      ..invalidate(placeProvider)
      ..invalidate(snapshotProvider);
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
    _tick = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
  }

  void _stopTimers() {
    _refresh?.cancel();
    _tick?.cancel();
  }
}

/// The page of the [kind] of [view]: notices, the graph, then the map. It keeps
/// its map while the app is open, and a pull reads the forecast again.
class _ViewPage extends ConsumerStatefulWidget {
  const _ViewPage({
    required this.index,
    required this.kind,
    required this.onReload,
    required this.pages,
    required this.passes,
    required this.view,
  });

  /// Its place in [pages].
  final int index;

  final ViewKind kind;

  /// Reads the place and the forecast again.
  final VoidCallback onReload;

  /// The pages: this one reads its data only while it is on the screen.
  final PageController pages;

  /// A tap on a button slides to another view: this one only passes by.
  final bool passes;

  final RainView view;

  @override
  ConsumerState<_ViewPage> createState() {
    return _ViewPageState();
  }
}

class _ViewPageState extends ConsumerState<_ViewPage> with AutomaticKeepAliveClientMixin {
  /// The last data: a page out of the screen reads none.
  AsyncValue<PlaceData<Object>> _last = const AsyncLoading();

  /// The last refresh by hand: the graph and the map show their loader again.
  var _refresh = noRefresh;

  /// Shown once: before it, the page loads no map.
  var _seen = false;

  /// A part of the page is on the screen.
  var _shown = true;

  @override
  bool get wantKeepAlive {
    return true;
  }

  FutureProvider<PlaceData<Object>> get _data {
    return switch ((widget.kind, widget.view)) {
      (ViewKind.rain, RainView.now) => rainProvider,
      (ViewKind.temperature, RainView.now) => nextHourTemperaturesProvider,
      _ => hourlyProvider,
    };
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final active = _shown && !widget.passes;
    _seen |= active;
    if (active) _last = ref.watch(_data);
    final data = _dataHere();
    // The first load for this place. Not after an error: the page tells it.
    final first = data == null && !_last.hasError;
    final reading = ref.watch(placeProvider);
    // A failed reading keeps its last place: it can be the old one.
    final place = data == null && reading.hasError ? null : reading.value;
    final top = _top(place, data);
    final map = place == null || !_seen ? null : _map(place);
    // The first time, the graph and the map tell the wait.
    final updates = _refresh.runs || _last.isLoading && !first;
    final waits = _refresh.runs || first;
    return TickerMode(
      enabled: active,
      child: LongWait(
        builder: (context, {required held}) => SpinningRefresh(
          // The icon fills the disc: its gradient reaches the edge.
          color: AppLogo.color,
          mark: const AppLogo(size: SpinningRefresh.size),
          onRefresh: _refreshByHand,
          refreshing: held,
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              // As high as the screen: it only takes the pull.
              physics: const AlwaysScrollableScrollPhysics(),
              primary: false,
              child: SizedBox(
                height: box.maxHeight,
                child: LongWait(
                  builder: (context, {required held}) {
                    // After an error, nothing holds the page.
                    final moves = waits || held && top != null && !_last.hasError;
                    return _Fitted(
                      map: map,
                      message: switch (_last.error) {
                        final error? when top == null && !moves && !needsUser(error) => ContentMessage.failed(
                          icon: switch (error) {
                            LocationFailure() => Icons.location_off_outlined,
                            _ => Icons.cloud_off,
                          },
                          onRetry: _refreshByHand,
                          text: context.texts.problem(error),
                        ),
                        _ => null,
                      },
                      notices: _Notices(
                        error: _last.error,
                        hasContent: top != null,
                        hasTop: moves || top != null,
                        onReload: _refreshByHand,
                        temperature: widget.kind == ViewKind.temperature,
                        view: widget.view,
                      ),
                      top: moves
                          ? ViewSkeleton(
                              shape: switch (widget.kind) {
                                ViewKind.rain => GraphShape.bars,
                                ViewKind.temperature => GraphShape.line,
                              },
                            )
                          : top,
                    );
                  },
                  run: _seen ? _refresh.count : null,
                  waiting: waits,
                ),
              ),
            ),
          ),
        ),
        run: updates ? 0 : null,
        waiting: updates,
      ),
    );
  }

  @override
  void dispose() {
    widget.pages.removeListener(_follow);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    widget.pages.addListener(_follow);
    // A new place on this page: the page waits as after a pull. Not the
    // chosen place: its listeners come before the place of the forecasts.
    ref.listenManual(
      shownPlaceProvider.select((saved) => saved?.place),
      (
        _,
        _,
      ) {
        if (!_shown || widget.passes) return;
        // After the providers: they cannot start again in their own update.
        scheduleMicrotask(() {
          if (mounted) unawaited(_refreshByHand());
        });
      },
    );
  }

  /// The last data, for the place that shows. If the forecast of a new place
  /// fails, [_last] still has the one of the old place.
  Object? _dataHere() {
    final saved = ref.watch(shownPlaceProvider)?.place;
    return switch (_last.value) {
      final last? when last.saved == saved => last.data,
      _ => null,
    };
  }

  void _follow() {
    final page = widget.pages.page;
    if (page == null) return;
    final shown = (page - widget.index).abs() < 1;
    if (shown == _shown) return;
    setState(() => _shown = shown);
  }

  /// Null without the key of the maps of the temperature.
  Widget? _map(Place place) {
    final view = widget.view;
    if (widget.kind == ViewKind.rain) {
      return RainMap(
        place: place,
        refresh: _refresh,
        view: view,
      );
    }
    if (ref.watch(temperatureProvider) == null) return null;
    final now = ref.watch(clockProvider)();
    final (model, steps) = switch (view.period) {
      null => (TemperatureModel.aromePi, nextHoursSteps(now)),
      final period => (TemperatureModel.arome, [period.middle(now)]),
    };
    return TemperatureMap(
      model: model,
      place: place,
      refresh: _refresh,
      steps: steps,
      view: view,
    );
  }

  Future<void> _refreshByHand() async {
    final count = _refresh.count + 1;
    setState(() => _refresh = HandRefresh(count: count, runs: true));
    widget.onReload();
    // If not, a map of the same hour keeps its grid.
    ref.invalidate(temperatureGridProvider);
    try {
      await ref.read(_data.future);
    } on LocationFailure {
      // The screen shows it: the loaders only wait.
    } on SourceFailure {
      // The same.
    } finally {
      if (mounted && _refresh.count == count) {
        setState(() => _refresh = HandRefresh(count: count, runs: false));
      }
    }
  }

  Widget? _temperature(
    Object? data, {
    required DateTime now,
    required String? place,
  }) {
    switch ((data, widget.view.period)) {
      case (final TemperatureReading reading, null) when reading.steps.isNotEmpty:
        final times = [for (final step in reading.steps) step.time];
        return TemperatureView(
          headline: degreesText(reading.steps.first.value),
          hours: GraphHours(
            end: times.last,
            start: times.first,
            times: times,
          ),
          place: place,
          steps: reading.steps,
          updated: reading.updated,
        );
      case (final HourlyForecast forecast, final period?):
        final day = forecast.day(period, now);
        final range = day.range;
        if (range == null) return null;
        return TemperatureView(
          headline: context.texts.temperatureRange(
            highest: degreesText(range.highest),
            lowest: degreesText(range.lowest),
          ),
          hours: day.hours,
          place: place,
          steps: day.temperatures,
          updated: forecast.updated,
        );
      default:
        return null;
    }
  }

  /// The place, the headline and the graph of [data]. Null with no data.
  Widget? _top(
    Place? place,
    Object? data,
  ) {
    final now = ref.watch(clockProvider)();
    final saved = ref.watch(shownPlaceProvider);
    final name = saved?.name.value ?? _town(place);
    // The user chose this place: the line stays, to choose another one.
    if (data == null && _last.hasError && (saved != null || _last.hasValue)) {
      return name == null ? null : PlaceLine(place: name, updated: null);
    }
    if (widget.kind == ViewKind.temperature) {
      final view = _temperature(data, now: now, place: name);
      // The data came, with no temperature in it.
      final none = view == null && data != null && !_last.isLoading;
      return none
          ? Text(
              context.texts.noTemperature,
              style: TextTheme.of(context).titleMedium,
            )
          : view;
    }
    final isDay = place == null || sunIsUp(place, now);
    return switch ((data, widget.view.period)) {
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
  }

  /// The name of the town of [place]. "Here" with no name: the user can still
  /// open the menu of the places. Null while it loads.
  String? _town(Place? place) {
    if (place == null) return null;
    final town = ref.watch(placeNameProvider(roundedPlace(place)));
    if (town.value case final name?) return name.value;
    return town.isLoading ? null : context.texts.here;
  }
}
