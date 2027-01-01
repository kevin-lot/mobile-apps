/// A page whose list has rows to select: see [SelectionScaffold].
library;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';
import 'row_selection.dart';

/// What the touches on a row do for the selection of its list.
class SelectableRow {
  const SelectableRow({
    required this.isSelected,
    required this.isSelecting,
    required this.onLongPress,
    required this.onSelect,
  });

  final bool isSelected;

  /// The list has a selection: a tap is for it, and each row shows its
  /// [SelectionCheck].
  final bool isSelecting;

  /// Starts the selection with this row. In a selection, selects all the rows
  /// from the one touched last.
  final VoidCallback onLongPress;

  /// A tap in a selection: selects the row, or not any more.
  final VoidCallback onSelect;
}

/// The round mark of a row in a selection. It pops in with the selection, then
/// the check swaps with a bounce at each tap.
class SelectionCheck extends StatelessWidget {
  const SelectionCheck({
    super.key,
    required this.isSelected,
    this.size,
  });

  final bool isSelected;

  /// Of the artwork that it replaces: the title does not move.
  final double? size;

  /// Behind a selected row.
  static Color rowColor(BuildContext context) {
    return ColorScheme.of(context).secondaryContainer.withValues(alpha: 0.6);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: PopIn(
        child: SwapIcon(
          isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
          color: isSelected ? ColorScheme.of(context).primary : null,
        ),
      ),
    );
  }
}

/// The one way to select rows in Podkast: design/podkast/feature/selection.md.
/// A long press starts, [selectionBar] replaces [titleBar], and Back ends.
class SelectionScaffold<K> extends StatefulWidget {
  const SelectionScaffold({
    super.key,
    required this.body,
    required this.listed,
    required this.selectionBar,
    required this.titleBar,
    this.bottomBar,
  });

  /// The page under the bar. Each row gets its touches from its key.
  final Widget Function(SelectableRow Function(K key) rowOf) body;

  final Widget? bottomBar;

  /// The rows that can be selected, in their order. A row that leaves it
  /// leaves the selection.
  final List<K> listed;

  /// The actions on the selection. Each one calls `onEnd`.
  final PreferredSizeWidget Function({
    required VoidCallback onEnd,
    required RowSelection<K> selection,
  })
  selectionBar;

  final PreferredSizeWidget titleBar;

  @override
  State<SelectionScaffold<K>> createState() {
    return _SelectionScaffoldState<K>();
  }
}

class _SelectionScaffoldState<K> extends State<SelectionScaffold<K>> {
  var _selection = RowSelection<K>();

  @override
  Widget build(BuildContext context) {
    final selecting = !_selection.isEmpty;
    return PopScope(
      // Back ends selecting first.
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _end();
      },
      child: Scaffold(
        appBar: SwitchingAppBar(
          child: selecting ? widget.selectionBar(onEnd: _end, selection: _selection) : widget.titleBar,
        ),
        body: widget.body(_rowOf),
        bottomNavigationBar: widget.bottomBar,
      ),
    );
  }

  @override
  void didUpdateWidget(SelectionScaffold<K> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // An action must not count a row that the user does not see.
    _selection = _selection.among(widget.listed);
  }

  void _end() {
    setState(() => _selection = RowSelection());
  }

  SelectableRow _rowOf(K key) {
    final selecting = !_selection.isEmpty;
    void toggle() {
      setState(() => _selection = _selection.toggled(key, listed: widget.listed));
    }

    return SelectableRow(
      isSelected: _selection.contains(key),
      isSelecting: selecting,
      onLongPress: selecting
          ? () => setState(() => _selection = _selection.extendedTo(key, listed: widget.listed))
          : toggle,
      onSelect: toggle,
    );
  }
}
