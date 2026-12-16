/// The underlined link of an action: see design/design-system.md.
library;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// An underlined link, for the action of a section. In the violet of the app
/// when [brand] (Clear, Delete all), grey when [onPressed] is null.
class TextLink extends StatelessWidget {
  const TextLink(
    this.label, {
    super.key,
    required this.onPressed,
    this.brand = false,
  });

  /// The space between the text and the edge of the tap area.
  static const inset = 4.0;

  final bool brand;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final color = switch ((onPressed, brand)) {
      // Greyed as a Material control that is off.
      (null, _) => colors.onSurface.withValues(alpha: 0.38),
      // Also on a page in the colors of a podcast.
      (_, true) => AppColors.of(context).brand,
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
