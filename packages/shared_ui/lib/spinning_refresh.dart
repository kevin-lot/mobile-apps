/// The one loader of the apps: an image that turns, in place of the spinner.
/// Pull to refresh shows it too.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// A [SpinningMark] that turns while it is on the screen: a wait with no pull,
/// as a map that loads.
class MarkLoader extends StatefulWidget {
  const MarkLoader({super.key, required this.mark, this.color});

  /// The circle under [mark]. The theme's surface when null.
  final Color? color;

  final Widget mark;

  @override
  State<MarkLoader> createState() => _MarkLoaderState();
}

/// [mark] in a circle of [size] that turns with [turns]. Without animations,
/// it does not turn.
class SpinningMark extends StatelessWidget {
  const SpinningMark({
    super.key,
    required this.mark,
    required this.turns,
    this.color,
  });

  static const size = 40.0;

  /// The circle under [mark]: its edge shows around it. The theme's surface
  /// when null.
  final Color? color;

  final Widget mark;

  /// One turn from 0 to 1.
  final Animation<double> turns;

  @override
  Widget build(BuildContext context) {
    final reduced = animationsOff(context);
    return AnimatedBuilder(
      animation: turns,
      builder: (context, child) => Transform.rotate(
        angle: reduced ? 0 : 2 * math.pi * turns.value,
        child: child,
      ),
      child: Material(
        clipBehavior: Clip.antiAlias,
        color: color,
        elevation: 3,
        shape: const CircleBorder(),
        child: SizedBox.square(dimension: size, child: mark),
      ),
    );
  }
}

/// [mark] comes down with the finger or while [refreshing]. It spins only
/// while a refresh runs. Without animations, it does not turn.
class SpinningRefresh extends StatefulWidget {
  const SpinningRefresh({
    super.key,
    required this.child,
    required this.mark,
    this.color,
    this.onRefresh,
    this.refreshing = false,
  });

  /// How far to pull to bring the mark to its place: about where a release
  /// starts the refresh.
  static const pullFor = 100.0;

  /// Where it stops while the refresh runs, from the top.
  static const restsAt = 24.0;

  static const size = SpinningMark.size;

  /// The scroll view to pull.
  final Widget child;

  /// The circle under [mark]: its edge shows around it. The theme's surface
  /// when null.
  final Color? color;

  /// Shown in a circle of [size].
  final Widget mark;

  /// What a pull does. When null, the screen has no pull: the mark only shows
  /// while [refreshing].
  final RefreshCallback? onRefresh;

  /// A refresh that the user did not pull runs, for example the first one.
  final bool refreshing;

  @override
  State<SpinningRefresh> createState() => _SpinningRefreshState();
}

class _MarkLoaderState extends State<MarkLoader>
    with SingleTickerProviderStateMixin {
  late final _turns = AnimationController(
    duration: const Duration(seconds: 1),
    vsync: this,
  );

  @override
  Widget build(BuildContext context) =>
      SpinningMark(color: widget.color, mark: widget.mark, turns: _turns);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (animationsOff(context)) {
      _turns.stop();
      return;
    }
    if (!_turns.isAnimating) _turns.repeat();
  }

  @override
  void dispose() {
    _turns.dispose();
    super.dispose();
  }
}

class _SpinningRefreshState extends State<SpinningRefresh>
    with TickerProviderStateMixin {
  /// From above the list to its place, with no finger.
  late final _drop = AnimationController(
    duration: const Duration(milliseconds: 250),
    vsync: this,
  );

  late final _spin = AnimationController(
    duration: const Duration(seconds: 1),
    vsync: this,
  );

  /// How far the finger pulled, in logical pixels. Negative when the list
  /// goes down more than it was pulled.
  var _pull = 0.0;

  /// [SpinningRefresh.refreshing], as the mark follows it.
  var _refreshing = false;

  /// The mark is there for [_refreshing], or fades out after it.
  var _showing = false;

  RefreshIndicatorStatus? _status;

  /// A refresh runs: the mark is at its place and spins.
  bool get _busy =>
      _refreshing ||
      _status == RefreshIndicatorStatus.snap ||
      _status == RefreshIndicatorStatus.refresh;

  bool get _pulling =>
      _status == RefreshIndicatorStatus.drag ||
      _status == RefreshIndicatorStatus.armed;

  /// 0 above the list, 1 at its place. A cancelled pull fades where the finger
  /// left it: above the list for a scroll down from the top.
  double get _reach =>
      !_refreshing && (_pulling || _status == RefreshIndicatorStatus.canceled)
      ? (_pull / SpinningRefresh.pullFor).clamp(0.0, 1.0)
      : _drop.value;

  @override
  Widget build(BuildContext context) {
    final shown = _pulling || _busy;
    final onRefresh = widget.onRefresh;
    return Stack(
      children: [
        RefreshIndicator.noSpinner(
          notificationPredicate: onRefresh == null
              ? (_) => false
              : defaultScrollNotificationPredicate,
          onRefresh: onRefresh ?? () async {},
          onStatusChange: _onStatus,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: widget.child,
          ),
        ),
        // Only while pulled or refreshing, and while it fades out after.
        if (_status != null || _showing)
          AnimatedBuilder(
            animation: _drop,
            builder: (context, child) => Positioned(
              left: 0,
              right: 0,
              top:
                  -SpinningRefresh.size +
                  (SpinningRefresh.restsAt + SpinningRefresh.size) * _reach,
              // With no pull, out of sight: its shadow would show under the
              // top.
              child: Offstage(offstage: _reach == 0, child: child),
            ),
            child: Semantics(
              label: _busy ? 'Updating' : null,
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: Center(
                    child: AnimatedOpacity(
                      duration: motionDuration(
                        context,
                        const Duration(milliseconds: 200),
                      ),
                      // Faded out: out of the tree.
                      onEnd: () {
                        if (shown) return;
                        setState(() {
                          _showing = false;
                          _status = null;
                        });
                      },
                      opacity: shown ? 1 : 0,
                      child: SpinningMark(
                        color: widget.color,
                        mark: widget.mark,
                        turns: _spin,
                      ),
                    ),
                  ),
                ),
              ),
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
  void didUpdateWidget(SpinningRefresh oldWidget) {
    super.didUpdateWidget(oldWidget);
    _follow();
  }

  @override
  void dispose() {
    _drop.dispose();
    _spin.dispose();
    super.dispose();
  }

  /// Shows or hides the mark when [SpinningRefresh.refreshing] changes.
  void _follow() {
    if (widget.refreshing == _refreshing) {
      _turn();
      return;
    }
    final from = _status == null && !_showing ? 0.0 : _reach;
    _refreshing = widget.refreshing;
    final reduced = animationsOff(context);
    if (_refreshing) {
      // A cancelled pull is over: the refresh has the mark now.
      if (_status == RefreshIndicatorStatus.canceled) _status = null;
      _showing = true;
      _drop.value = reduced ? 1 : from;
      if (!reduced) _drop.forward();
    }
    if (!_refreshing && reduced) _showing = false;
    // The finger only scrolls the list: the mark fades at its place.
    if (!_refreshing && _pulling && _pull <= 0) _status = null;
    // A short wait: the mark goes back up from where it is, with no flash.
    if (!_refreshing && _status == null && _drop.isAnimating) _drop.reverse();
    // The finger has the mark now: it holds it upright.
    if (!_refreshing && _pulling) _spin.value = 0;
    _turn();
  }

  /// Without animations, nothing fades: the mark goes with the status. If
  /// not, the fade's onEnd would call setState during a build.
  bool _goneAtOnce(RefreshIndicatorStatus? status) =>
      animationsOff(context) &&
      switch (status) {
        RefreshIndicatorStatus.done ||
        RefreshIndicatorStatus.canceled ||
        null => true,
        _ => false,
      };

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || !_pulling) return false;
    final more = switch (notification) {
      // Clamping (Android): the list stays, the finger goes on.
      OverscrollNotification(:final overscroll) => -overscroll,
      // Bouncing, or the finger goes back: the list itself moves.
      ScrollUpdateNotification(:final scrollDelta?) => -scrollDelta,
      _ => 0.0,
    };
    final before = _pull;
    _pull += more;
    // A scroll down from the top moves no mark: no build for it.
    if (more != 0 && math.max(before, _pull) > 0) setState(() {});
    return false;
  }

  void _onStatus(RefreshIndicatorStatus? status) {
    final busy = switch (status) {
      // Snap comes just before the refresh, and the indicator does not
      // always tell the refresh: it spins from the snap.
      RefreshIndicatorStatus.snap || RefreshIndicatorStatus.refresh => true,
      _ => false,
    };
    // From armed, the finger only goes back: the same pull goes on.
    final starts =
        status == RefreshIndicatorStatus.drag &&
        _status != RefreshIndicatorStatus.armed;
    if (starts) _pull = 0;
    if (starts && !_refreshing) _spin.value = 0;
    // The refresh has the mark, or had it: the end of a pull leaves it there.
    final over =
        _goneAtOnce(status) ||
        status == RefreshIndicatorStatus.canceled &&
            (_refreshing || _status == null);
    setState(() => _status = over ? null : status);
    if (busy) _drop.value = 1;
    _turn();
  }

  /// Spins while a refresh runs.
  void _turn() {
    if (!_busy || animationsOff(context)) {
      _spin.stop();
      return;
    }
    if (!_spin.isAnimating) _spin.repeat();
  }
}
