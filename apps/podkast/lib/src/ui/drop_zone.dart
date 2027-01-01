/// The zone at the bottom of the podcasts during a drag: see [DropZone].
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';

import 'texts.dart';

/// What a drop in the zone does. It is [lit] with something over it.
class DropZone extends StatelessWidget {
  /// For a category.
  const DropZone.deleteCategory({
    super.key,
    required this.lit,
  }) : _deletes = true;

  /// For a podcast.
  const DropZone.newCategory({
    super.key,
    required this.lit,
  }) : _deletes = false;

  final bool lit;

  final bool _deletes;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return Material(
      color: colors.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const .all(8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: .all(color: colors.outline, width: 1.5),
              borderRadius: cardRadius,
              color: lit ? colors.secondaryContainer : null,
            ),
            child: Row(
              mainAxisAlignment: .center,
              spacing: 8,
              children: [
                Icon(
                  _deletes ? Icons.delete_outline : Icons.add,
                  color: _deletes ? colors.error : null,
                ),
                Flexible(
                  child: Text(
                    _deletes ? context.texts.dropToDeleteCategory : context.texts.dropToAddCategory,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
