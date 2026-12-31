import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';

/// Where the compact player sits, from the window's shape: [isLandscape]
/// decides, for the two apps. Its limits are in `shared_ui`.
enum PlayerDock {
  /// Portrait (and narrow windows): a bar under each screen.
  bottom,

  /// Landscape: a column on the left, full height, next to each screen.
  side;

  /// Width of the side column.
  static const sideWidth = 280.0;

  /// The way a finger opens the player: -1 up, 1 to the right.
  double get opening {
    return switch (this) {
      bottom => -1,
      side => 1,
    };
  }

  static PlayerDock of(BuildContext context) {
    return isLandscape(context) ? side : bottom;
  }
}
