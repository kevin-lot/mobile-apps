/// The bar at the top of the first screen of each app.
library;

import 'package:material_ui/material_ui.dart';

import 'layout.dart';
import 'texts.dart';

/// The logo, [title] and [actions], then the button of the settings. It is
/// lower in landscape: [logo] gives the logo at the size of the bar.
AppBar homeBar(
  BuildContext context, {
  required Widget Function(double size) logo,
  required VoidCallback onSettings,
  List<Widget> actions = const [],
  Widget? title,
}) {
  final low = isLandscape(context);
  return AppBar(
    actions: [
      ...actions,
      IconButton(
        icon: const Icon(Icons.settings_outlined),
        onPressed: onSettings,
        tooltip: context.sharedTexts.settings,
      ),
    ],
    leading: Center(child: logo(low ? 24 : 32)),
    title: title,
    titleSpacing: 4,
    titleTextStyle: TextTheme.of(context).titleMedium,
    toolbarHeight: low ? 48 : kToolbarHeight,
  );
}
