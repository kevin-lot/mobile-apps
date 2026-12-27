/// A line of the settings with a few choices: see [ChoiceTile].
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Shows the label of [value]. A tap opens the list of [choices], and
/// [onChosen] gets the one that the user takes.
class ChoiceTile<T> extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.choices,
    required this.icon,
    required this.label,
    required this.onChosen,
    required this.title,
    required this.value,
  });

  final List<T> choices;
  final IconData icon;
  final String Function(T choice) label;
  final ValueChanged<T> onChosen;
  final String title;
  final T value;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    onTap: () => unawaited(_choose(context)),
    subtitle: Text(label(value)),
    title: Text(title),
  );

  Future<void> _choose(BuildContext context) async {
    final answer = await showDialog<_Answer<T>>(
      builder: (context) => SimpleDialog(
        title: Text(title),
        children: [
          for (final choice in choices)
            ListTile(
              onTap: () => Navigator.of(context).pop(_Answer(choice)),
              selected: choice == value,
              title: Text(label(choice)),
              trailing: choice == value ? const Icon(Icons.check) : null,
            ),
        ],
      ),
      context: context,
    );
    if (answer != null) onChosen(answer.choice);
  }
}

/// The [choice] of the user, that can be null. No answer at all is a tap out of
/// the dialog.
class _Answer<T> {
  const _Answer(this.choice);

  final T choice;
}
