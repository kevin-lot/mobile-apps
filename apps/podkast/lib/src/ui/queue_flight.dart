/// "Play next": the episode's artwork flies to the compact player, which
/// bumps when it lands. It shows where the episode went.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/addresses.dart';
import 'artwork.dart';
import 'motion.dart';

/// Where a queued episode lands: the artwork of a compact player (mini or
/// side). The one of the screen on top receives it.
class FlightTarget extends StatefulWidget {
  const FlightTarget({
    super.key,
    required this.child,
  });

  /// How long the bump of the landing takes.
  static const bump = Duration(milliseconds: 300);

  final Widget child;

  @override
  State<FlightTarget> createState() {
    return _FlightTargetState();
  }
}

/// The artwork on its way: an arc up then down to [to], getting smaller.
class _Flight extends StatefulWidget {
  const _Flight({
    required this.artworkUrl,
    required this.from,
    required this.onLanded,
    required this.to,
  });

  static const duration = Duration(milliseconds: 600);

  /// How high the arc rises above the straight line.
  static const lift = 80.0;

  /// The size of the artwork when it starts.
  static const size = 48.0;

  final ArtworkUrl? artworkUrl;
  final Rect from;
  final VoidCallback onLanded;
  final Rect to;

  @override
  State<_Flight> createState() {
    return _FlightState();
  }
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  // No flight without animations: see [flyToPlayer].
  late final _controller = AnimationController(duration: _Flight.duration, vsync: this);
  late final _curve = CurvedAnimation(
    curve: Curves.easeInOutCubic,
    parent: _controller,
  );

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      key: const ValueKey('queue-flight'),
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) {
          final t = _curve.value;
          final size = _Flight.size + (widget.to.shortestSide - _Flight.size) * t;
          final center =
              widget.from.center +
              (widget.to.center - widget.from.center) * t -
              Offset(0, _Flight.lift * math.sin(math.pi * t));
          return Stack(
            children: [
              Positioned.fromRect(
                rect: Rect.fromCenter(
                  center: center,
                  height: size,
                  width: size,
                ),
                child: Opacity(opacity: 1 - 0.4 * t, child: child),
              ),
            ],
          );
        },
        child: Material(
          clipBehavior: Clip.antiAlias,
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: FittedBox(
            child: Artwork(
              size: _Flight.size,
              url: widget.artworkUrl,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(widget.onLanded);
  }
}

class _FlightTargetState extends State<FlightTarget> with SingleTickerProviderStateMixin {
  /// The targets on screen, in any route.
  static final _all = <_FlightTargetState>{};

  late final _bump = AnimationController(duration: FlightTarget.bump, vsync: this);

  /// The target of the screen on top, if any.
  static _FlightTargetState? get current {
    return _all.where((target) => ModalRoute.of(target.context)?.isCurrent ?? true).firstOrNull;
  }

  /// Its place on the screen.
  Rect? get rect {
    return _rectOf(context);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _bump,
      builder: (context, child) => Transform.scale(
        scale: 1 + 0.12 * math.sin(math.pi * _bump.value),
        child: child,
      ),
      child: widget.child,
    );
  }

  void bump() {
    _bump.forward(from: 0);
  }

  @override
  void dispose() {
    _all.remove(this);
    _bump.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _all.add(this);
  }
}

/// Flies [artworkUrl] from [from] to the compact player. Nothing without
/// animations or without a compact player on screen.
void flyToPlayer(
  BuildContext from,
  ArtworkUrl? artworkUrl,
) {
  if (animationsOff(from)) return;
  final target = _FlightTargetState.current;
  final start = _rectOf(from);
  final end = target?.rect;
  if (target == null || start == null || end == null) return;
  final overlay = Overlay.maybeOf(from, rootOverlay: true);
  if (overlay == null) return;
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Flight(
      artworkUrl: artworkUrl,
      from: start,
      onLanded: () {
        entry
          ..remove()
          ..dispose();
        if (target.mounted) target.bump();
      },
      to: end,
    ),
  );
  overlay.insert(entry);
}

/// The place of [context]'s box on the screen; null when it has none.
Rect? _rectOf(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize || !box.attached) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}
