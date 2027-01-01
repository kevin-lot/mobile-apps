/// The buttons that change the view: see [KindButtons] and [ViewBar].
library;

import 'package:material_ui/material_ui.dart';

import 'rain_view.dart';
import 'texts.dart';

/// What a view shows. The views of the rain come first, then the others.
enum ViewKind {
  rain,
  temperature;

  /// On its button.
  String label(MeteokTexts texts) {
    return switch (this) {
      rain => texts.rain,
      temperature => texts.temperature,
    };
  }
}

/// The rain or the temperature, in the bar at the top.
class KindButtons extends StatelessWidget {
  const KindButtons({
    super.key,
    required this.onSelected,
    required this.selected,
  });

  final void Function(ViewKind kind) onSelected;

  final ViewKind selected;

  @override
  Widget build(BuildContext context) {
    // Smaller on a narrow screen or with large letters: a label stays on one line.
    return FittedBox(
      fit: .scaleDown,
      child: SegmentedButton(
        onSelectionChanged: (kinds) => onSelected(kinds.single),
        segments: [
          for (final kind in ViewKind.values)
            ButtonSegment(
              label: Text(kind.label(context.texts)),
              value: kind,
            ),
        ],
        selected: {selected},
        showSelectedIcon: false,
        style: const ButtonStyle(visualDensity: VisualDensity.compact),
      ),
    );
  }
}

/// The next hour, +24 h or +48 h, in the bar at the bottom.
class ViewBar extends StatelessWidget {
  const ViewBar({
    super.key,
    required this.onSelected,
    required this.selected,
  });

  final void Function(RainView view) onSelected;

  final RainView selected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      destinations: [
        for (final view in RainView.values)
          _Destination(
            icon: view.icon,
            label: view.label(context.texts),
          ),
      ],
      onDestinationSelected: (index) => onSelected(RainView.values[index]),
      selectedIndex: selected.index,
    );
  }
}

/// A view in the bar at the bottom. [NavigationDestination] puts its tooltip
/// at its own place: this one is at the place of the theme.
class _Destination extends StatelessWidget {
  const _Destination({
    required this.icon,
    required this.label,
  });

  final IconData icon;

  final String label;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      // The label already says it.
      excludeFromSemantics: true,
      message: label,
      child: NavigationDestination(
        icon: Icon(icon),
        label: label,
        tooltip: '',
      ),
    );
  }
}
