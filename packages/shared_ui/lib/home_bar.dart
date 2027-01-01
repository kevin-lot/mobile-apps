/// The bar at the top of the first screen of each app: see [HomeBar].
library;

import 'package:material_ui/material_ui.dart';

import 'texts.dart';

/// The logo, [title] and [actions], then the button of the settings.
class HomeBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeBar({
    super.key,
    required this.isLow,
    required this.logo,
    required this.onSettings,
    this.actions = const [],
    this.title,
  });

  final List<Widget> actions;

  /// In landscape. The screen tells it: it reads the height before the build.
  final bool isLow;

  /// The logo at the size of the bar.
  final Widget Function(double size) logo;

  final VoidCallback onSettings;

  final Widget? title;

  @override
  Size get preferredSize {
    return Size.fromHeight(heightOf(isLow: isLow));
  }

  static double heightOf({required bool isLow}) {
    return isLow ? 48 : kToolbarHeight;
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      actions: [
        ...actions,
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          onPressed: onSettings,
          tooltip: context.sharedTexts.settings,
        ),
      ],
      leading: Center(child: logo(isLow ? 24 : 32)),
      title: title,
      titleSpacing: 4,
      titleTextStyle: TextTheme.of(context).titleMedium,
      toolbarHeight: heightOf(isLow: isLow),
    );
  }
}
