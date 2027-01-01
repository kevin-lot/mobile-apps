/// A list in the order of the user: see [OrderedList].
library;

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'list_divider.dart';
import 'swipe_to_remove.dart';

/// A row that the finger holds to move it: lit, and over the other rows.
class LiftedRow extends StatelessWidget {
  const LiftedRow({
    super.key,
    required this.child,
    required this.lift,
  });

  final Widget child;

  /// From 0, in the list, to 1, held.
  final double lift;

  @override
  Widget build(BuildContext context) {
    final ThemeData(:colorScheme, :scaffoldBackgroundColor) = Theme.of(context);
    return Material(
      color: Color.lerp(
        scaffoldBackgroundColor,
        colorScheme.secondaryContainer,
        lift,
      ),
      elevation: 6 * lift,
      child: child,
    );
  }
}

/// The [items] in the order of the user. A long press moves a row, a swipe
/// removes it, and an added row unfolds: see design/design-system.md.
class OrderedList<T> extends StatefulWidget {
  const OrderedList({
    super.key,
    required this.items,
    required this.keyOf,
    required this.onMove,
    required this.onRemove,
    required this.removeLabel,
    required this.rowBuilder,
    this.footer,
    this.header,
    this.padding,
  });

  final Widget? footer;
  final Widget? header;
  final List<T> items;

  /// One key for each item, also after a move.
  final Key Function(T item) keyOf;

  /// The index before the move, and the index after it.
  final void Function(int from, int to) onMove;

  /// Runs when the row has folded: the page can be closed, and the list can
  /// have another order.
  final Future<void> Function(T item) onRemove;

  final EdgeInsets? padding;

  /// The name of the removal for a screen reader.
  final String removeLabel;

  final Widget Function(T item, int index) rowBuilder;

  @override
  State<OrderedList<T>> createState() {
    return _OrderedListState<T>();
  }
}

class _OrderedListState<T> extends State<OrderedList<T>> {
  /// The rows of the last build; null before the first one, whose rows are
  /// there from the start.
  Set<Key>? _shown;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final before = _shown;
    _shown = {for (final item in items) widget.keyOf(item)};
    return ReorderableListView.builder(
      footer: widget.footer,
      header: widget.header,
      itemBuilder: (context, index) {
        final item = items[index];
        final key = widget.keyOf(item);
        return SwipeToRemove(
          key: key,
          label: widget.removeLabel,
          onRemove: () => widget.onRemove(item),
          unfolds: before != null && !before.contains(key),
          child: Column(
            mainAxisSize: .min,
            children: [
              widget.rowBuilder(item, index),
              if (index < items.length - 1) const ListDivider(),
            ],
          ),
        );
      },
      itemCount: items.length,
      // Indexes already adjusted for the removed item.
      onReorderItem: widget.onMove,
      onReorderStart: (_) => unawaited(HapticFeedback.mediumImpact()),
      padding: widget.padding,
      proxyDecorator: (child, _, animation) => AnimatedBuilder(
        animation: animation,
        builder: (context, child) => LiftedRow(
          lift: Curves.easeInOut.transform(animation.value),
          child: child ?? const SizedBox.shrink(),
        ),
        child: child,
      ),
    );
  }
}
