/// What the app needs from the user: see [SetupCard].
library;

import 'package:material_ui/material_ui.dart';

/// A thing that the user must set before the app works: a permission, a key, a
/// folder. [text] tells what it is for, and the button does it.
class SetupCard extends StatelessWidget {
  const SetupCard({
    super.key,
    required this.action,
    required this.icon,
    required this.onAction,
    required this.text,
  });

  /// From this size of the text, the button is under it: beside it, the text
  /// would have no place on a narrow phone.
  static const largeText = 1.25;

  final String action;
  final IconData icon;
  final VoidCallback onAction;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final isLarge = MediaQuery.textScalerOf(context).scale(1) >= largeText;
    final words = Text(
      text,
      style: TextStyle(color: colors.onSecondaryContainer),
    );
    final button = TextButton(onPressed: onAction, child: Text(action));
    return Container(
      decoration: BoxDecoration(
        borderRadius: .circular(12),
        color: colors.secondaryContainer,
      ),
      padding: const .fromLTRB(12, 8, 8, 8),
      child: Row(
        children: [
          Icon(icon, color: colors.onSecondaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: isLarge
                ? Column(crossAxisAlignment: .start, children: [words, button])
                : words,
          ),
          if (!isLarge) button,
        ],
      ),
    );
  }
}
