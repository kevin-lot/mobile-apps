/// A list in the order of the user: see [OrderedList].
library;

import 'package:material_ui/material_ui.dart';

import 'list_divider.dart';
import 'swipe_to_remove.dart';

/// Builds the row of [item], with [handle] at its end: it moves the row.
typedef OrderedRowBuilder<T> = Widget Function(
  T item,
  int index,
  Widget handle,
);

/// The [items] in the order of the user. The handle of a row moves it, a swipe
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

  final OrderedRowBuilder<T> rowBuilder;

  @override
  State<OrderedList<T>> createState() => _OrderedListState<T>();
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
              widget.rowBuilder(
                item,
                index,
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.drag_handle),
                  ),
                ),
              ),
              if (index < items.length - 1) const ListDivider(),
            ],
          ),
        );
      },
      itemCount: items.length,
      // Indexes already adjusted for the removed item.
      onReorderItem: widget.onMove,
      padding: widget.padding,
    );
  }
}
