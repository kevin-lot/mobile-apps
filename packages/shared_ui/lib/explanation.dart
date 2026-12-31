import 'package:material_ui/material_ui.dart';

import 'layout.dart';

/// A text that explains a page or a section.
class Explanation extends StatelessWidget {
  const Explanation(
    this.text, {
    super.key,
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .symmetric(horizontal: screenMargin, vertical: 8),
      child: Text(
        text,
        style: TextTheme.of(context).bodyMedium?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
      ),
    );
  }
}
