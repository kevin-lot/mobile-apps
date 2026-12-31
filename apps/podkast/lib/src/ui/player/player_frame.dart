/// Docks the compact player next to a screen, where [PlayerDock] says.
library;

import 'package:material_ui/material_ui.dart';

import '../layout.dart';
import '../podcast_colors.dart';
import 'mini_player.dart';
import 'side_player.dart';

/// A screen with the compact player docked where [PlayerDock] says: its
/// bottom bar ([builder]), or a [SidePlayer] on its left.
class PlayerFrame extends StatelessWidget {
  const PlayerFrame({
    super.key,
    required this.builder,
  });

  final Widget Function(BuildContext context, Widget? bottomBar) builder;

  /// The same tree in both docks, so turning the phone keeps the screen's state
  /// (scroll, loaded episodes, live queries).
  @override
  Widget build(BuildContext context) {
    final side = PlayerDock.of(context) == PlayerDock.side;
    return Row(
      children: [
        if (side) const NowPlayingColors(child: SidePlayer()),
        Expanded(
          key: const ValueKey('screen'),
          child: builder(
            context,
            side ? null : const NowPlayingColors(child: MiniPlayer()),
          ),
        ),
      ],
    );
  }
}
