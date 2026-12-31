/// The line over the podcasts of a category: see [CategoryHeading].
library;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/layout.dart';

import '../library/podcast_stats.dart';
import '../models/category.dart';
import 'podcast_tile_marks.dart';
import 'texts.dart';

/// The name of a category, and at its right how many episodes are started and
/// new in it. With [onRename], a field takes the place of the name.
class CategoryHeading extends StatelessWidget {
  const CategoryHeading({
    super.key,
    required this.counts,
    required this.name,
    this.onRename,
    this.onTap,
  });

  /// The space around it, and between the podcasts under it.
  static const padding = 12.0;

  final ListeningCounts counts;
  final String name;

  /// Gets the name of the field, or null when it has none.
  final ValueChanged<CategoryName?>? onRename;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: switch (onRename) {
              final onRename? => _NameField(name: name, onDone: onRename),
              null => InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const .all(padding),
                  child: CategoryTitle(name),
                ),
              ),
            },
          ),
          // A long name or a large font never pushes the counts out.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width / 2),
            child: FittedBox(fit: .scaleDown, child: _Counts(counts)),
          ),
          const SizedBox(width: padding),
        ],
      ),
    );
  }
}

/// The name of a category, as the title of a section.
class CategoryTitle extends StatelessWidget {
  const CategoryTitle(
    this.name, {
    super.key,
  });

  final String name;

  @override
  Widget build(BuildContext context) {
    return Text(
      name,
      maxLines: 1,
      overflow: .ellipsis,
      style: TextTheme.of(context).titleSmall?.copyWith(color: AppColors.of(context).brand),
    );
  }
}

/// The name of a category under the finger during a drag, raised: its middle is
/// under the finger.
class LiftedCategoryTitle extends StatelessWidget {
  const LiftedCategoryTitle(
    this.name, {
    super.key,
  });

  final String name;

  @override
  Widget build(BuildContext context) {
    return FractionalTranslation(
      translation: const Offset(-0.5, -0.5),
      child: Material(
        borderRadius: cardRadius,
        elevation: 8,
        child: Padding(
          padding: const .all(CategoryHeading.padding),
          child: CategoryTitle(name),
        ),
      ),
    );
  }
}

class _Counts extends StatelessWidget {
  const _Counts(this.counts);

  final ListeningCounts counts;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final ListeningCounts(:fresh, :started) = counts;
    return Row(
      spacing: 8,
      children: [
        if (started > 0)
          StartedCount(
            colors: colors,
            count: started,
            exact: true,
          ),
        if (fresh > 0)
          NewBadge(
            colors: colors,
            count: fresh,
            exact: true,
          ),
      ],
    );
  }
}

/// The field of the name: its text is selected, so the user types over it. The
/// end of the typing, or a tap out of it, gives the name.
class _NameField extends StatefulWidget {
  const _NameField({
    required this.name,
    required this.onDone,
  });

  final String name;
  final ValueChanged<CategoryName?> onDone;

  @override
  State<_NameField> createState() {
    return _NameFieldState();
  }
}

class _NameFieldState extends State<_NameField> {
  late final _text = TextEditingController(text: widget.name)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.name.length,
    );
  final _focus = FocusNode();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .symmetric(horizontal: CategoryHeading.padding),
      child: TextField(
        autofocus: true,
        controller: _text,
        decoration: InputDecoration(
          hintText: context.texts.categoryName,
          isDense: true,
        ),
        focusNode: _focus,
        inputFormatters: [
          LengthLimitingTextInputFormatter(CategoryName.maxLength),
        ],
        onTapOutside: (_) => _focus.unfocus(),
        style: TextTheme.of(context).titleSmall,
        textCapitalization: .sentences,
        textInputAction: .done,
      ),
    );
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocus)
      ..dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  /// "Done" on the keyboard also takes the focus away.
  void _onFocus() {
    if (!_focus.hasFocus) widget.onDone(CategoryName.tryParse(_text.text));
  }
}
