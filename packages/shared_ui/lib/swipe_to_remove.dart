/// A row that a swipe removes: see design/design-system.md.
library;

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// What a swiped row uncovers: a remove icon, on the side that the row leaves.
class RemoveBackground extends StatelessWidget {
  const RemoveBackground({
    super.key,
    required this.alignment,
  });

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      // Grey: only the icon is red, the gesture stays clear without a big red area.
      color: colors.surfaceContainerHighest,
      child: Align(
        alignment: alignment,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Icon(
            Icons.remove_circle_outline,
            color: colors.error,
          ),
        ),
      ),
    );
  }
}

/// A row that unfolds when [unfolds] (just added). A swipe to either side, or
/// the action [label] of a screen reader, folds it away before [onRemove].
class SwipeToRemove extends StatefulWidget {
  const SwipeToRemove({
    super.key,
    required this.child,
    required this.label,
    required this.onRemove,
    this.unfolds = false,
  });

  static const duration = Duration(milliseconds: 250);

  /// For a swiped row to leave the screen, or to come back.
  static const swipeDuration = Duration(milliseconds: 200);

  final Widget child;
  final String label;
  final Future<void> Function() onRemove;
  final bool unfolds;

  @override
  State<SwipeToRemove> createState() {
    return _SwipeToRemoveState();
  }
}

class _SwipeToRemoveState extends State<SwipeToRemove> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    value: widget.unfolds ? 0 : 1,
    vsync: this,
  );
  late final _curve = CurvedAnimation(
    curve: Curves.easeOutCubic,
    parent: _controller,
    reverseCurve: Curves.easeInCubic,
  );
  var _removing = false;

  @override
  Widget build(BuildContext context) {
    return SizeTransition(
      sizeFactor: _curve,
      child: FadeTransition(
        opacity: _curve,
        // A screen reader does not swipe: it gets the same removal as an action.
        child: Semantics(
          customSemanticsActions: {
            CustomSemanticsAction(label: widget.label): _remove,
          },
          child: Dismissible(
            background: const RemoveBackground(alignment: Alignment.centerLeft),
            key: const ValueKey('swipe-to-remove'),
            movementDuration: motionDuration(context, SwipeToRemove.swipeDuration),
            onDismissed: (_) => _remove(),
            // The row folds itself away.
            resizeDuration: null,
            secondaryBackground: const RemoveBackground(alignment: Alignment.centerRight),
            child: widget.child,
          ),
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = motionDuration(context, SwipeToRemove.duration);
    if (_controller.isDismissed && !_removing) _controller.forward();
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _remove() async {
    if (_removing) return;
    _removing = true;
    final onRemove = widget.onRemove;
    try {
      await _controller.reverse().orCancel;
    } on TickerCanceled {
      // The page closed during the fold: the row still goes.
    }
    await onRemove();
  }
}
