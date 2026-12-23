/// What the app needs from the user: see [SetupCard].
library;

import 'package:material_ui/material_ui.dart';

import 'layout.dart';

/// A thing that the user must set, at the top of the screen with the other
/// cards. The button, or a tap on the card, sets it or opens its settings line.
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
    return Material(
      borderRadius: cardRadius,
      clipBehavior: .antiAlias,
      color: colors.secondaryContainer,
      child: InkWell(
        // A screen reader has the button.
        excludeFromSemantics: true,
        onTap: onAction,
        child: Padding(
          padding: const .fromLTRB(12, 8, 8, 8),
          child: Row(
            children: [
              Icon(icon, color: colors.onSecondaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: isLarge
                    ? Column(
                        crossAxisAlignment: .start,
                        children: [words, button],
                      )
                    : words,
              ),
              if (!isLarge) button,
            ],
          ),
        ),
      ),
    );
  }
}
