/// The animations of the app; each one honours the system setting that
/// removes animations (see [motionDuration]).
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/motion.dart';

import '../models/addresses.dart';

export 'package:shared_ui/motion.dart';

/// The artwork of [feedUrl] flies from its tile to its page's header and back.
/// Without animations, it stays in place.
class ArtworkHero extends StatelessWidget {
  const ArtworkHero({super.key, required this.child, required this.feedUrl});

  final Widget child;
  final FeedUrl feedUrl;

  /// One tag for each podcast: a route shows each podcast's artwork once.
  static Object tagOf(FeedUrl feedUrl) => ('artwork', feedUrl);

  @override
  Widget build(BuildContext context) {
    if (animationsOff(context)) return child;
    return Hero(tag: tagOf(feedUrl), child: child);
  }
}

/// Item [index] fades in and rises, [step] after the one before, in the
/// window of its [EntranceStagger]. After this window, it shows at once.
class Entrance extends StatefulWidget {
  const Entrance({super.key, required this.child, required this.index});

  static const duration = Duration(milliseconds: 450);

  /// The items after it come with it: a long list does not keep the last
  /// ones waiting.
  static const maxSteps = 10;

  static const step = Duration(milliseconds: 70);

  final Widget child;
  final int index;

  @override
  State<Entrance> createState() => _EntranceState();
}

/// Lets the [Entrance] items come in one after another, in the first [window]
/// only. Items scrolled to or added later show at once.
class EntranceStagger extends StatefulWidget {
  const EntranceStagger({
    super.key,
    required this.child,
    this.replaysOnResume = false,
    this.shuffle,
  });

  static const window = Duration(milliseconds: 1000);

  final Widget child;
  final bool replaysOnResume;
  final math.Random? shuffle;

  @override
  State<EntranceStagger> createState() => _EntranceStaggerState();
}

/// Lets the [ArtworkHero] in [child] fly only while the scroll shows it. If
/// not, it would come from its place far above the screen.
class FliesWhenVisible extends StatefulWidget {
  const FliesWhenVisible({super.key, required this.child});

  final Widget child;

  @override
  State<FliesWhenVisible> createState() => _FliesWhenVisibleState();
}

/// Runs the animation of [builder] in a loop of [period] while [running];
/// it stays where it is otherwise. Still without animations.
class Looping extends StatefulWidget {
  const Looping({
    super.key,
    required this.builder,
    required this.period,
    required this.running,
    this.from = 0,
  });

  /// Draws a frame of the loop, from 0 to 1.
  final Widget Function(BuildContext context, Animation<double> time) builder;

  /// Where the loop starts, and rests before it runs.
  final double from;
  final Duration period;
  final bool running;

  @override
  State<Looping> createState() => _LoopingState();
}

/// An [IconButton] whose icon nudges in [direction] (a quick turn and
/// back, with a squeeze) when pressed: the ±10 s buttons.
class NudgeIconButton extends StatefulWidget {
  const NudgeIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.direction = AxisDirection.right,
    this.iconSize,
  });

  /// [AxisDirection.left]: counter-clockwise (back); the others clockwise.
  final AxisDirection direction;

  final IconData icon;
  final double? iconSize;
  final VoidCallback? onPressed;
  final String tooltip;

  @override
  State<NudgeIconButton> createState() => _NudgeIconButtonState();
}

/// [child] grows in with a small bounce when it first shows. An
/// [AnimatedSwitcher] does not animate its first child.
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child});

  static const duration = Duration(milliseconds: 350);

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    builder: (context, scale, child) =>
        Transform.scale(scale: scale, child: child),
    curve: Curves.easeOutBack,
    duration: motionDuration(context, duration),
    tween: Tween(begin: 0, end: 1),
    child: child,
  );
}

/// [child] sinks under the finger, then springs back with a bounce. It only
/// listens: the tap goes to the button.
class Squish extends StatefulWidget {
  const Squish({super.key, required this.child});

  /// How far it sinks: 1 is its full size.
  static const pressed = 0.85;

  final Widget child;

  @override
  State<Squish> createState() => _SquishState();
}

/// [icon] that swaps with a quick scale and fade when it changes: play and
/// pause.
class SwapIcon extends StatelessWidget {
  const SwapIcon(this.icon, {super.key, this.color, this.size});

  final Color? color;
  final IconData icon;
  final double? size;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: motionDuration(context, const Duration(milliseconds: 200)),
    switchInCurve: Curves.easeOutBack,
    switchOutCurve: Curves.easeIn,
    transitionBuilder: (child, animation) => ScaleTransition(
      scale: Tween(begin: 0.6, end: 1.0).animate(animation),
      child: FadeTransition(opacity: animation, child: child),
    ),
    child: Icon(icon, color: color, key: ValueKey(icon), size: size),
  );
}

/// An app bar that gives way to another: the new one comes down as the old
/// one fades. The bars need distinct keys.
class SwitchingAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SwitchingAppBar({super.key, required this.child});

  static const duration = Duration(milliseconds: 320);

  final PreferredSizeWidget child;

  @override
  Size get preferredSize => child.preferredSize;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: motionDuration(context, duration),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, -1),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    ),
    child: child,
  );
}

class _EntranceStaggerState extends State<EntranceStagger> {
  late final _stagger = _Stagger(widget.shuffle);
  AppLifecycleListener? _lifecycle;
  Timer? _timer;

  @override
  Widget build(BuildContext context) =>
      _StaggerScope(stagger: _stagger, child: widget.child);

  @override
  void dispose() {
    _lifecycle?.dispose();
    _timer?.cancel();
    _stagger.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _closeLater();
    if (widget.replaysOnResume) {
      _lifecycle = AppLifecycleListener(onResume: _replay);
    }
  }

  void _closeLater() {
    _timer?.cancel();
    _timer = Timer(EntranceStagger.window, () => _stagger.open = false);
  }

  void _replay() {
    _stagger.replay();
    _closeLater();
  }
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    duration: Entrance.duration,
    value: 1,
    vsync: this,
  );
  late final _curve = CurvedAnimation(
    curve: Curves.easeOutCubic,
    parent: _controller,
  );
  _Stagger? _stagger;
  Timer? _wait;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curve,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.15),
        end: Offset.zero,
      ).animate(_curve),
      child: widget.child,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stagger != null) return;
    final stagger = context
        .getInheritedWidgetOfExactType<_StaggerScope>()
        ?.stagger;
    if (stagger == null) return;
    _stagger = stagger..addListener(_enter);
    if (!_hasScrolled()) _enter();
  }

  @override
  void dispose() {
    _stagger?.removeListener(_enter);
    _wait?.cancel();
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// Fades in and rises, after its steps, while the stagger is open.
  void _enter() {
    final stagger = _stagger;
    if (stagger == null || !stagger.open) return;
    if (animationsOff(context)) return;
    _wait?.cancel();
    _controller.value = 0;
    _wait = Timer(Entrance.step * stagger.stepsOf(widget.index), () {
      if (mounted) _controller.forward();
    });
  }

  /// Whether the list has left its top: the item then shows at once. The
  /// position, not "is scrolling": a scroll in steps rests between two steps.
  bool _hasScrolled() {
    final position = Scrollable.maybeOf(context)?.position;
    return position != null && position.hasPixels && position.pixels > 0;
  }
}

class _FliesWhenVisibleState extends State<FliesWhenVisible> {
  var _visible = true;

  ScrollPosition? _position;

  @override
  Widget build(BuildContext context) =>
      HeroMode(enabled: _visible, child: widget.child);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.removeListener(_onScroll);
    _position = Scrollable.maybeOf(context)?.position?..addListener(_onScroll);
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    final box = context.findRenderObject();
    final position = _position;
    if (box is! RenderBox || !box.hasSize || position == null) return;
    final top = RenderAbstractViewport.of(box).getOffsetToReveal(box, 0).offset;
    final visible = position.pixels < top + box.size.height;
    if (visible != _visible) setState(() => _visible = visible);
  }
}

class _LoopingState extends State<Looping> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(
    duration: widget.period,
    value: widget.from,
    vsync: this,
  );

  @override
  Widget build(BuildContext context) => widget.builder(context, _time);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(Looping oldWidget) {
    super.didUpdateWidget(oldWidget);
    _time.duration = widget.period;
    // repeat() keeps its first period: start again with the new one.
    if (widget.period != oldWidget.period) _time.stop();
    _follow();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  void _follow() {
    final still = animationsOff(context);
    if (widget.running && !still) {
      if (!_time.isAnimating) _time.repeat();
      return;
    }
    _time.stop();
  }
}

class _NudgeIconButtonState extends State<NudgeIconButton>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 320);

  late final _controller = AnimationController(
    duration: _duration,
    vsync: this,
  );

  late final _scale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.85), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 0.85, end: 1.0), weight: 60),
  ]).animate(_controller);

  /// Out to an eighth of a turn, then back.
  late final _turns = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 0.125,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.125,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 60,
    ),
  ]).animate(_controller);

  @override
  Widget build(BuildContext context) {
    final sign = widget.direction == AxisDirection.left ? -1.0 : 1.0;
    return IconButton(
      icon: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => Transform.rotate(
          angle: sign * _turns.value * 2 * math.pi,
          child: Transform.scale(scale: _scale.value, child: child),
        ),
        child: Icon(widget.icon),
      ),
      iconSize: widget.iconSize,
      onPressed: widget.onPressed == null ? null : _pressed,
      tooltip: widget.tooltip,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _pressed() {
    _controller
      ..duration = motionDuration(context, _duration)
      ..forward(from: 0);
    widget.onPressed?.call();
  }
}

class _SquishState extends State<Squish> with SingleTickerProviderStateMixin {
  /// Soft: it goes past its size once or twice before it settles.
  static const _spring = SpringDescription(
    damping: 12,
    mass: 1,
    stiffness: 500,
  );

  /// The push of a quick tap: it sinks most of the way, then bounces back.
  static const _tapVelocity = 20.0;

  /// 0 at rest, 1 pressed; below 0 while it bounces back.
  late final _press = AnimationController.unbounded(vsync: this);

  Offset _start = Offset.zero;

  /// The finger down, until it lifts or turns into a drag.
  int? _pointer;

  /// Waits as a tap does: a drag that starts on [child] never sinks it.
  Timer? _wait;

  @override
  Widget build(BuildContext context) => Listener(
    // Its full box: a finger on the blank space around the child sinks it too.
    behavior: HitTestBehavior.translucent,
    onPointerCancel: _cancel,
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    child: AnimatedBuilder(
      animation: _press,
      builder: (context, child) => Transform.scale(
        scale: 1 - (1 - Squish.pressed) * _press.value,
        child: child,
      ),
      child: widget.child,
    ),
  );

  @override
  void dispose() {
    _wait?.cancel();
    _press.dispose();
    super.dispose();
  }

  void _cancel(PointerCancelEvent event) {
    if (event.pointer != _pointer) return;
    _release(velocity: 0);
  }

  void _down(PointerDownEvent event) {
    if (animationsOff(context) || _pointer != null) return;
    _pointer = event.pointer;
    _start = event.position;
    _wait = Timer(kPressTimeout, () {
      _press.animateTo(
        1,
        curve: Curves.easeOut,
        duration: const Duration(milliseconds: 90),
      );
    });
  }

  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer) return;
    if ((event.position - _start).distance <= kTouchSlop) return;
    // A drag, not a tap.
    _release(velocity: 0);
  }

  void _release({required double velocity}) {
    _wait?.cancel();
    _pointer = null;
    _press.animateWith(SpringSimulation(_spring, _press.value, 0, velocity));
  }

  void _up(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    // Lifted before it sank: a quick tap still gets its bounce.
    final quick = _wait?.isActive ?? false;
    _release(velocity: quick ? _tapVelocity : 0);
  }
}

/// Whether the items still come in one after the other, and when. It
/// tells the items on screen when they must come in again.
class _Stagger extends ChangeNotifier {
  _Stagger(this._shuffle);

  final _steps = <int, int>{};
  var open = true;

  final math.Random? _shuffle;

  /// The items come in again, in a new random order.
  void replay() {
    _steps.clear();
    open = true;
    notifyListeners();
  }

  /// How many [Entrance.step]s the item [index] waits: its place, or a
  /// random one (the same at each rebuild).
  int stepsOf(int index) {
    final shuffle = _shuffle;
    if (shuffle == null) return math.min(index, Entrance.maxSteps);
    return _steps.putIfAbsent(
      index,
      () => shuffle.nextInt(Entrance.maxSteps + 1),
    );
  }
}

class _StaggerScope extends InheritedWidget {
  const _StaggerScope({required super.child, required this.stagger});

  final _Stagger stagger;

  @override
  bool updateShouldNotify(_StaggerScope oldWidget) => false;
}
