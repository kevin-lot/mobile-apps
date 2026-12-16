/// The underlined link of an action: see design/design-system.md.
library;

import 'package:material_ui/material_ui.dart';

/// An underlined link, for the action of a section. In the color of the titles
/// when [neutral] (Clear, Delete all), grey when [onPressed] is null.
class TextLink extends StatelessWidget {
  const TextLink(
    this.label, {
    super.key,
    required this.onPressed,
    this.neutral = false,
  });

  /// The space between the text and the edge of the tap area.
  static const inset = 4.0;

  final String label;
  final bool neutral;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final color = switch ((onPressed, neutral)) {
      // Greyed as a Material control that is off.
      (null, _) => colors.onSurface.withValues(alpha: 0.38),
      (_, true) => colors.onSurface,
      _ => colors.primary,
    };
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: InkWell(
        borderRadius: BorderRadius.circular(4),
        onTap: onPressed,
        // The touch target of Android: 48 dp high, the text in the middle.
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: Align(
            heightFactor: 1,
            widthFactor: 1,
            child: Padding(
              padding: const .symmetric(horizontal: inset),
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
        ),
      ),
    );
  }
}
