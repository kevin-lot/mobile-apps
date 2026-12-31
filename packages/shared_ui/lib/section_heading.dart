/// The title of a section of a page: see design/design-system.md.
library;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'layout.dart';
import 'text_link.dart';

/// The title of a section, in the color of the app, with its [action] at the
/// right: a [TextLink], for example.
class SectionHeading extends StatelessWidget {
  const SectionHeading(
    this.title, {
    super.key,
    this.action,
  });

  final Widget? action;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // The text of the link is at the margin; its tap area goes past it.
      padding: .fromLTRB(
        screenMargin,
        16,
        action == null ? screenMargin : screenMargin - TextLink.inset,
        4,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextTheme.of(context).titleSmall?.copyWith(color: AppColors.of(context).brand),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
