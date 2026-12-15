/// The underlined link of an action: see design/design-system.md.
library;

import 'package:material_ui/material_ui.dart';

/// An underlined link, for the action of a section. Red when it deletes
/// ([destructive]), grey when [onPressed] is null.
class TextLink extends StatelessWidget {
  const TextLink(
    this.label, {
    super.key,
    required this.onPressed,
    this.destructive = false,
  });

  /// The space between the text and the edge of the tap area.
  static const inset = 4.0;

  final bool destructive;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final color = switch ((onPressed, destructive)) {
      // Greyed as a Material control that is off.
      (null, _) => colors.onSurface.withValues(alpha: 0.38),
      (_, true) => colors.error,
      _ => colors.primary,
    };
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onPressed,
        child: Padding(
          padding: const .symmetric(horizontal: inset, vertical: 6),
          child: Text(
            label,
            style: TextTheme.of(context).labelLarge?.copyWith(
              color: color,
              decoration: TextDecoration.underline,
              decorationColor: color,
            ),
          ),
        ),
      ),
    );
  }
}
