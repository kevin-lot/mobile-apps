import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/section_heading.dart';

/// Actions of an [ActionsPage] on one subject, under a text that explains them.
class ActionSection {
  const ActionSection({
    required this.actions,
    required this.text,
    required this.title,
  });

  final List<PageAction> actions;
  final String text;
  final String title;
}

/// A page of the settings that explains its actions: sections, each with a text
/// and its buttons at the right.
class ActionsPage extends StatelessWidget {
  const ActionsPage({
    super.key,
    required this.sections,
    required this.title,
    this.header = const [],
  });

  /// Before the sections: an [Explanation], for example.
  final List<Widget> header;

  final List<ActionSection> sections;
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SingleChildScrollView(
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            ...header,
            for (final section in sections) ...[
              SectionHeading(section.title),
              Explanation(section.text),
              Padding(
                padding: const .fromLTRB(screenMargin, 4, screenMargin, 8),
                child: Wrap(
                  alignment: .end,
                  spacing: 8,
                  children: [
                    for (final action in section.actions) _Button(action),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// A text that explains a page or a section.
class Explanation extends StatelessWidget {
  const Explanation(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const .symmetric(horizontal: screenMargin, vertical: 8),
    child: Text(
      text,
      style: TextTheme.of(context).bodyMedium
          ?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
    ),
  );
}

/// A button of an [ActionSection].
class PageAction {
  const PageAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.main = false,
  });

  final IconData icon;
  final String label;

  /// The action that most users want: its button is the stronger one.
  final bool main;

  final VoidCallback onPressed;
}

class _Button extends StatelessWidget {
  const _Button(this.action);

  final PageAction action;

  @override
  Widget build(BuildContext context) {
    final PageAction(:icon, :label, :main, :onPressed) = action;
    return main
        ? FilledButton.tonalIcon(
            icon: Icon(icon),
            label: Text(label),
            onPressed: onPressed,
          )
        : OutlinedButton.icon(
            icon: Icon(icon),
            label: Text(label),
            onPressed: onPressed,
          );
  }
}
