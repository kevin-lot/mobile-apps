/// The part of a page that a card shows to the user: see [BlinkingTarget].
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// The part of a page that the user must see: the page scrolls to it, and its
/// background blinks. With no animations, the background stays for the same time.
class BlinkingTarget extends StatefulWidget {
  const BlinkingTarget({super.key, this.section, required this.child});

  final Widget child;

  /// The part that the page scrolls to, when it is larger than what blinks: a
  /// card with its title. Null: what blinks.
  final BuildContext? section;

  @override
  State<BlinkingTarget> createState() => _BlinkingTargetState();
}

class _BlinkingTargetState extends State<BlinkingTarget>
    with SingleTickerProviderStateMixin {
  static const _blinks = 3;

  late final _blink = AnimationController(
    // Its time is the same when the system removes the animations.
    animationBehavior: .preserve,
    duration: const Duration(milliseconds: 3000),
    vsync: this,
  );

  /// The page comes in first.
  late final _strength = CurvedAnimation(
    curve: const Interval(0.2, 1),
    parent: _blink,
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _strength,
    builder: (context, child) => Material(
      color: ColorScheme.of(context).secondaryContainer
          .withValues(alpha: _alpha(steady: animationsOff(context))),
      child: child,
    ),
    child: widget.child,
  );

  @override
  void dispose() {
    _strength.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_blink.forward());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        Scrollable.ensureVisible(
          widget.section ?? context,
          duration: motionDuration(context, Durations.medium4),
        ),
      );
    });
  }

  double _alpha({required bool steady}) {
    if (steady) return _blink.isCompleted ? 0 : 1;
    return math
        .pow(math.sin(math.pi * _blinks * _strength.value), 2)
        .toDouble();
  }
}
