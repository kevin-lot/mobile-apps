/// The bar of a list while rows are selected: see [SelectionBar].
library;

import 'package:material_ui/material_ui.dart';

import 'texts.dart';

/// The [count] of the selected rows, a cross that ends the selection
/// ([onEnd]), and the [actions] on it.
class SelectionBar extends StatelessWidget implements PreferredSizeWidget {
  const SelectionBar({
    super.key,
    required this.actions,
    required this.count,
    required this.onEnd,
  });

  final List<Widget> actions;

  final int count;

  final VoidCallback onEnd;

  @override
  Size get preferredSize {
    return const Size.fromHeight(kToolbarHeight);
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      actions: actions,
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: onEnd,
        tooltip: context.texts.endSelection,
      ),
      title: Text(context.texts.selectedCount(count: count)),
    );
  }
}
