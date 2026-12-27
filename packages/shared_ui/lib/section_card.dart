/// The cards of the pages of the settings: see design/design-system.md.
library;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'blinking_target.dart';
import 'layout.dart';
import 'section_heading.dart';

/// A button of a [SectionCard], as wide as the card.
class CardButton extends StatelessWidget {
  const CardButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.main = false,
  });

  final IconData icon;
  final String label;

  /// The action that most users want: its button is the stronger one.
  final bool main;

  /// Null: off.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => main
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

/// A page of the settings, with a [SectionCard] for each subject.
class CardPage extends StatelessWidget {
  const CardPage({super.key, required this.title, required this.children});

  final List<Widget> children;
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    // Not a lazy list: a target must exist before the page scrolls to it.
    body: SingleChildScrollView(
      child: SafeArea(
        top: false,
        child: Column(crossAxisAlignment: .stretch, children: children),
      ),
    ),
  );
}

/// A short line of a [SectionCard], after a check.
class CardPoint extends StatelessWidget {
  const CardPoint(this.text, {super.key, this.included = true});

  /// If not, the line tells what the user does not get: a grey cross.
  final bool included;

  final String text;

  @override
  Widget build(BuildContext context) {
    final grey = ColorScheme.of(context).onSurfaceVariant;
    return Row(
      crossAxisAlignment: .start,
      spacing: 12,
      children: [
        Icon(
          included ? Icons.check : Icons.close,
          color: included ? AppColors.of(context).brand : grey,
          size: 20,
        ),
        Expanded(
          child: Text(
            text,
            style: TextTheme.of(context).bodyMedium
                ?.copyWith(color: included ? null : grey),
          ),
        ),
      ],
    );
  }
}

/// One subject of a [CardPage]: its [title], then under it a card with a short
/// [text], its [points], its fields and its buttons.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    this.isTarget = false,
    this.points = const [],
    this.state,
    this.text,
    this.children = const [],
  });

  final List<Widget> children;

  /// The page scrolls to this subject, and its card blinks.
  final bool isTarget;

  final List<CardPoint> points;

  /// At the right of the title.
  final Widget? state;

  /// Null: the title tells all.
  final String? text;

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final styles = TextTheme.of(context);
    final content = Padding(
      padding: const .all(16),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          if (text case final text?)
            Text(
              text,
              style: styles.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ...points,
          ...children,
        ],
      ),
    );
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        SectionHeading(title, action: state),
        Padding(
          padding: const .fromLTRB(screenMargin, 4, screenMargin, 12),
          child: Material(
            borderRadius: cardRadius,
            clipBehavior: .antiAlias,
            color: colors.surfaceContainer,
            child: isTarget
                ? BlinkingTarget(section: context, child: content)
                : content,
          ),
        ),
      ],
    );
  }
}
