/// The sections of the pages of the settings: see design/design-system.md.
library;

import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'blinking_target.dart';
import 'layout.dart';
import 'section_heading.dart';

/// One subject of a [SectionPage]: its [title], then a short [text], its
/// [points], its fields and its buttons, on the background of the page.
class PageSection extends StatelessWidget {
  const PageSection({
    super.key,
    required this.title,
    this.children = const [],
    this.isTarget = false,
    this.points = const [],
    this.state,
    this.text,
  });

  final List<Widget> children;

  /// The page scrolls to this subject, and it blinks.
  final bool isTarget;

  final List<SectionPoint> points;

  /// At the right of the title.
  final Widget? state;

  /// Null: the title tells all.
  final String? text;

  final String title;

  @override
  Widget build(BuildContext context) {
    final section = Column(
      crossAxisAlignment: .stretch,
      children: [
        SectionHeading(title, action: state),
        Padding(
          padding: const .fromLTRB(screenMargin, 4, screenMargin, 12),
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 8,
            children: [
              if (text case final text?)
                Text(
                  text,
                  style: TextTheme.of(context).bodyMedium?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
                ),
              ...points,
              ...children,
            ],
          ),
        ),
      ],
    );
    return isTarget ? BlinkingTarget(child: section) : section;
  }
}

/// A button of a [PageSection], as wide as the text.
class SectionButton extends StatelessWidget {
  const SectionButton({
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
  Widget build(BuildContext context) {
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

/// A page of the settings, with a [PageSection] for each subject.
class SectionPage extends StatelessWidget {
  const SectionPage({
    super.key,
    required this.children,
    required this.title,
  });

  final List<Widget> children;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      // Not a lazy list: a target must exist before the page scrolls to it.
      body: SingleChildScrollView(
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: .stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// A short line of a [PageSection], after a check.
class SectionPoint extends StatelessWidget {
  const SectionPoint(
    this.text, {
    super.key,
    this.included = true,
  });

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
            style: TextTheme.of(context).bodyMedium?.copyWith(color: included ? null : grey),
          ),
        ),
      ],
    );
  }
}
