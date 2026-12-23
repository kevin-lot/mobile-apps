/// The sizes that the apps share.
library;

import 'package:material_ui/material_ui.dart';

/// The height of the bar at the bottom, without the system bar: the mini
/// player of Podkast, the views of Meteok.
const bottomBarHeight = 82.0;

/// The corners of the cards, of the maps and of the inks of the actions.
const cardRadius = BorderRadius.all(Radius.circular(12));

/// Between the edge of the screen and its content: the one of a [ListTile],
/// so the texts line up.
const screenMargin = 16.0;

/// Clearly landscape: a phone on its side is about 2.2; a nearly square
/// window stays as in portrait.
const _landscapeAspectRatio = 1.5;

/// A window less wide than this stays as in portrait.
const _landscapeWidth = 600.0;

/// A phone on its side: the height is scarce.
bool isLandscape(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width >= _landscapeWidth &&
      size.width >= size.height * _landscapeAspectRatio;
}
